import Foundation

public struct SheetImport: Equatable, Sendable {
    public struct Lookalike: Equatable, Identifiable, Sendable {
        public let new: Subscription
        public let existing: Subscription

        public var id: Subscription.ID { new.id }
    }

    public private(set) var subscriptions: [Subscription]
    public private(set) var added: [Subscription] = []
    public private(set) var lookalikes: [Lookalike] = []
    public let updatedCount: Int
    public let unchangedCount: Int

    public init(_ data: Data, into existing: [Subscription], currency: String) throws {
        guard let text = String(data: data, encoding: .utf8) else { throw SheetError.notText }
        let rows = CSV.rows(in: text.replacing("\u{FEFF}", with: ""))
        let columns = (rows.first ?? []).map { SubscriptionSheet.Column(rawValue: $0.trimmed.lowercased()) }
        for column in SubscriptionSheet.Column.required where !columns.contains(column) {
            throw SheetError.missingColumn(column.rawValue)
        }

        var merged = existing
        var used: Set<UUID> = []
        var new: [Subscription] = []
        var unmatched = existing
        var updated = 0, unchanged = 0
        for (index, fields) in rows.enumerated().dropFirst() where fields.contains(where: { !$0.trimmed.isEmpty }) {
            var values: [SubscriptionSheet.Column: String] = [:]
            for (column, field) in zip(columns, fields) {
                if let column { values[column] = field.trimmed }
            }
            let row = SheetRow(number: index + 1, values: values)
            let id = values[.id].flatMap(UUID.init).flatMap { used.contains($0) ? nil : $0 }
            let position = id.flatMap { id in merged.firstIndex { $0.id == id } }
            let subscription = try row.subscription(
                id: id ?? UUID(), basedOn: position.map { merged[$0] }, currency: currency)
            if let position {
                if merged[position] == subscription { unchanged += 1 } else { updated += 1 }
                merged[position] = subscription
                unmatched.removeAll { $0.id == subscription.id }
            } else if let same = unmatched.firstIndex(where: { $0.isSamePlan(as: subscription) }) {
                unchanged += 1
                unmatched.remove(at: same)
            } else {
                new.append(subscription)
            }
            used.insert(subscription.id)
        }
        let pairs = Self.closestPairs(new, unmatched)
        let paired = Set(pairs.map(\.id))
        let additions = new.filter { !paired.contains($0.id) }
        lookalikes = pairs
        added = additions
        subscriptions = merged + additions
        updatedCount = updated
        unchangedCount = unchanged
    }

    public var addedCount: Int { added.count }
    public var hasChanges: Bool { addedCount + updatedCount > 0 }

    public var addedWithoutApp: [UUID: String] {
        Dictionary(uniqueKeysWithValues: added.filter { $0.appID == nil }.map { ($0.id, $0.name) })
    }

    public func adding(_ chosen: Set<Lookalike.ID>) -> SheetImport {
        var result = self
        let extra = lookalikes.filter { chosen.contains($0.id) }.map(\.new)
        result.subscriptions += extra
        result.added += extra
        result.lookalikes.removeAll { chosen.contains($0.id) }
        return result
    }

    private static func closestPairs(_ new: [Subscription], _ existing: [Subscription]) -> [Lookalike] {
        let pairs = new.flatMap { subscription in
            existing.filter { $0.looksLike(subscription) }.map { Lookalike(new: subscription, existing: $0) }
        }
        var used: Set<Subscription.ID> = []
        let closest = pairs.enumerated().sorted { ($0.element.differences, $0.offset) < ($1.element.differences, $1.offset) }
            .map(\.element)
            .filter { pair in
                guard used.isDisjoint(with: [pair.new.id, pair.existing.id]) else { return false }
                used.formUnion([pair.new.id, pair.existing.id])
                return true
            }
        return new.compactMap { subscription in closest.first { $0.id == subscription.id } }
    }
}

extension SheetImport.Lookalike {
    fileprivate var differences: Int {
        [
            new.price == existing.price && new.currency == existing.currency,
            new.firstCharge.day == existing.firstCharge.day, new.cycle == existing.cycle, new.badge == existing.badge,
        ].count { !$0 }
    }
}

public enum SheetError: LocalizedError, Equatable {
    case notText
    case missingColumn(String)
    case badValue(row: Int, column: String, expected: String)

    public var errorDescription: String? {
        switch self {
        case .notText: "This file is not a CSV file in UTF-8."
        case .missingColumn(let column): "The first row needs a column called “\(column)”."
        case .badValue(let row, let column, let expected): "Row \(row): “\(column)” needs \(expected)."
        }
    }
}

private struct SheetRow {
    let number: Int
    let values: [SubscriptionSheet.Column: String]

    func subscription(id: UUID, basedOn base: Subscription?, currency: String) throws -> Subscription {
        let name = try value(.name, expected: "a name") { $0 }
        let price = try value(.price, expected: "a number such as 9.99") { Decimal(sheetText: $0) }
        let first = try value(.firstPayment, expected: Self.dateExample) { CalendarDay(text: $0) }
        var result = base ?? Subscription(
            id: id, name: name, price: price, currency: currency, cycle: .monthly, firstCharge: first)
        result.name = name
        result.price = price
        result.firstCharge = first
        if let code = try optional(.currency, expected: "a code such as USD", parse: Self.currencyCode) {
            result.currency = code ?? result.currency
        }
        let cycles = BillingCycle.allCases.map(\.rawValue).joined(separator: ", ")
        if values[.billed]?.lowercased() == SubscriptionSheet.noCharges {
            result.hasCharges = false
        } else if let cycle = try optional(
            .billed, expected: "one of \(cycles), \(SubscriptionSheet.noCharges)",
            parse: { BillingCycle(rawValue: $0.lowercased()) }) {
            result.cycle = cycle ?? result.cycle
            result.hasCharges = true
        }
        if let end = try optional(.endDate, expected: Self.dateExample, parse: { CalendarDay(text: $0) }) {
            result.endDate = end
        }
        if let end = result.endDate, end < first {
            throw error(.endDate, expected: "a day after the first payment")
        }
        let categories = SubscriptionCategory.allCases.map(\.rawValue).joined(separator: ", ")
        if let category = try optional(
            .category, expected: "one of \(categories)", parse: { SubscriptionCategory(rawValue: $0.lowercased()) }) {
            result.category = category
        }
        if let label = try optional(
            .label, expected: "at most \(Subscription.badgeLimit) characters",
            parse: { $0.count <= Subscription.badgeLimit ? $0 : nil }) {
            result.badge = label
        }
        let services = UsageProvider.allCases.map(\.rawValue).joined(separator: ", ")
        if let usage = try optional(.aiLimits, expected: "one of \(services)", parse: { text in
            UsageProvider.allCases.first { $0.rawValue.lowercased() == text.lowercased() }
        }) {
            result.usage = usage
        }
        if let location = try optional(.toolLocation, expected: "a location", parse: { $0 }) {
            result.toolLocation = location
        }
        if let signIn = try optional(.account, expected: "an account", parse: { $0 }) { result.signIn = signIn }
        let clocks = LimitClock.allCases.map(\.rawValue).joined(separator: ", ")
        if let clock = try optional(.clock, expected: "one of \(clocks)", parse: { text in
            LimitClock.allCases.first { $0.rawValue.lowercased() == text.lowercased() }
        }) {
            result.clock = clock ?? .fiveHour
        }
        if let groups = try optional(.limitGroups, expected: "at most \(LimitGroup.mostShown) limit groups", parse: { text in
            let ids = text.split(separator: " ").map(String.init)
            return ids.count <= LimitGroup.mostShown ? ids : nil
        }) {
            result.limitGroups = groups ?? []
        }
        if let amount = try optional(.warnBelow, expected: "a number such as 5", parse: { Decimal(sheetText: $0) }) {
            result.warnBelow = amount
        }
        if let appID = try optional(.appID, expected: "a number", parse: { Int($0) }) { result.appID = appID }
        try setMarks(isPaid: true, from: .paid, in: &result)
        try setMarks(isPaid: false, from: .unpaid, in: &result)
        return result
    }

    private static let dateExample = "a date such as 2026-12-31"

    private static func currencyCode(_ text: String) -> String? {
        let code = text.uppercased()
        return code.count == 3 && code.allSatisfy { $0.isASCII && $0.isLetter } ? code : nil
    }

    private func setMarks(
        isPaid: Bool, from column: SubscriptionSheet.Column, in subscription: inout Subscription
    ) throws {
        let parsed = try optional(column, expected: "dates such as 2026-12-31, with spaces between them") { text in
            let days = text.split(separator: " ").map { CalendarDay(text: String($0)) }
            return days.contains(nil) ? nil : days.compactMap { $0 }
        }
        guard let parsed else { return }
        let days = Set(parsed ?? [])
        subscription.paymentMarks.removeAll { $0.isPaid == isPaid || days.contains($0.day) }
        subscription.paymentMarks += days.map { PaymentMark(day: $0, isPaid: isPaid) }
        subscription.paymentMarks.sort { $0.day < $1.day }
    }

    private func value<Value>(
        _ column: SubscriptionSheet.Column, expected: String, parse: (String) -> Value?
    ) throws -> Value {
        guard let text = values[column], !text.isEmpty, let value = parse(text) else {
            throw error(column, expected: expected)
        }
        return value
    }

    private func optional<Value>(
        _ column: SubscriptionSheet.Column, expected: String, parse: (String) -> Value?
    ) throws -> Value?? {
        guard let text = values[column] else { return nil }
        guard !text.isEmpty else { return .some(nil) }
        return try value(column, expected: expected, parse: parse)
    }

    private func error(_ column: SubscriptionSheet.Column, expected: String) -> SheetError {
        .badValue(row: number, column: column.rawValue, expected: expected)
    }
}

extension Subscription {
    fileprivate func looksLike(_ other: Subscription) -> Bool {
        if let badge, let otherBadge = other.badge, badge != otherBadge { return false }
        if let appID, let otherID = other.appID { return appID == otherID }
        return plainName == other.plainName
    }

    private var plainName: String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).filter { $0.isLetter || $0.isNumber }
    }

    fileprivate func isSamePlan(as other: Subscription) -> Bool {
        (name, badge, price, currency) == (other.name, other.badge, other.price, other.currency)
            && (cycle, firstCharge) == (other.cycle, other.firstCharge)
    }
}

extension Decimal {
    fileprivate init?(sheetText text: String) {
        guard text.wholeMatch(of: /[0-9]+(\.[0-9]+)?/) != nil else { return nil }
        self.init(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }
}

extension String {
    fileprivate var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
