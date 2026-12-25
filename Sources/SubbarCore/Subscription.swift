import Foundation

public enum BillingCycle: String, Codable, CaseIterable, Sendable {
    case weekly, monthly, quarterly, yearly

    var monthInterval: Int? {
        switch self {
        case .weekly: nil
        case .monthly: 1
        case .quarterly: 3
        case .yearly: 12
        }
    }
}

public struct Subscription: Identifiable, Hashable, Codable, Sendable {
    public static let badgeLimit = 3

    public let id: UUID
    public var name: String
    public var badge: String?
    public var price: Decimal
    public var currency: String
    public var cycle: BillingCycle
    public var firstCharge: CalendarDay
    public var endDate: CalendarDay?
    public var appID: Int?
    public var usage: UsageProvider?
    public var toolLocation: String?
    public var signIn: String?
    public var clock = LimitClock.fiveHour
    public var limitGroups: [String] = []
    public var hasCharges = true
    public var warnBelow: Decimal?
    public var paymentMarks: [PaymentMark] = []
    public var category: SubscriptionCategory?

    public init(
        id: UUID = UUID(),
        name: String,
        badge: String? = nil,
        price: Decimal,
        currency: String,
        cycle: BillingCycle,
        firstCharge: CalendarDay,
        endDate: CalendarDay? = nil,
        appID: Int? = nil,
        usage: UsageProvider? = nil,
        toolLocation: String? = nil,
        signIn: String? = nil
    ) {
        self.id = id
        self.name = name
        self.badge = badge
        self.price = price
        self.currency = currency
        self.cycle = cycle
        self.firstCharge = firstCharge
        self.endDate = endDate
        self.appID = appID
        self.usage = usage
        self.toolLocation = toolLocation
        self.signIn = signIn
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
        badge = try values.decodeIfPresent(String.self, forKey: .badge)
        price = try values.decode(Decimal.self, forKey: .price)
        currency = try values.decodeIfPresent(String.self, forKey: .currency)
            ?? decoder.userInfo[.fallbackCurrency] as? String ?? "USD"
        cycle = try values.decode(BillingCycle.self, forKey: .cycle)
        firstCharge = try values.decode(CalendarDay.self, forKey: .firstCharge)
        endDate = try values.decodeIfPresent(CalendarDay.self, forKey: .endDate)
        appID = try values.decodeIfPresent(Int.self, forKey: .appID)
        usage = try values.decodeIfPresent(UsageProvider.self, forKey: .usage)
        toolLocation = try values.decodeIfPresent(String.self, forKey: .toolLocation)
        signIn = try values.decodeIfPresent(String.self, forKey: .signIn)
        clock = try values.decodeIfPresent(LimitClock.self, forKey: .clock) ?? .fiveHour
        limitGroups = try values.decodeIfPresent([String].self, forKey: .limitGroups) ?? []
        hasCharges = try values.decodeIfPresent(Bool.self, forKey: .hasCharges) ?? true
        warnBelow = try values.decodeIfPresent(Decimal.self, forKey: .warnBelow)
        paymentMarks = try values.decodeIfPresent([PaymentMark].self, forKey: .paymentMarks) ?? []
        category = try values.decodeIfPresent(SubscriptionCategory.self, forKey: .category)
    }

    public func rebased(from original: Subscription, onto current: Subscription) -> Subscription {
        var result = self
        if appID == original.appID { result.appID = current.appID }
        if category == original.category { result.category = current.category }
        if paymentMarks == original.paymentMarks { result.paymentMarks = current.paymentMarks }
        return result
    }

    public func hasLowBalance(_ report: UsageReport) -> Bool {
        guard let warnBelow, let balance = report.balance else { return false }
        return balance.amount < warnBelow
    }

    public func limits(in report: UsageReport) -> [ShownLimits] {
        report.shown(limitGroups)
    }

    public func lowMeters(in report: UsageReport) -> [UsageMeter] {
        guard let warnBelow, report.balance == nil else { return [] }
        let limit = NSDecimalNumber(decimal: warnBelow).doubleValue
        return report.meters.filter { $0.remainingPercent < limit }
    }

    public var usageAccount: UsageAccount? {
        usage.map { UsageAccount(provider: $0, location: toolLocation, signIn: signIn, subscriptionID: id) }
    }
}

extension CodingUserInfoKey {
    static let fallbackCurrency = CodingUserInfoKey(rawValue: "fallbackCurrency")!
}
