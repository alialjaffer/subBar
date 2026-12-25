import Foundation

public enum SubscriptionSheet {
    static let noCharges = "none"

    enum Column: String, CaseIterable {
        case name, price, currency, billed
        case firstPayment = "first payment"
        case endDate = "end date"
        case category, label
        case aiLimits = "ai limits"
        case toolLocation = "tool location"
        case account, clock
        case limitGroups = "limit groups"
        case warnBelow = "warn below"
        case appID = "app id"
        case paid, unpaid, id

        static let required: [Column] = [.name, .price, .firstPayment]
    }

    private static let byteOrderMark = "\u{FEFF}"

    public static func data(for subscriptions: [Subscription]) -> Data {
        let rows = subscriptions.map { subscription in Column.allCases.map { subscription.text(in: $0) } }
        return Data((byteOrderMark + CSV.text([Column.allCases.map(\.rawValue)] + rows)).utf8)
    }
}

extension Subscription {
    fileprivate func text(in column: SubscriptionSheet.Column) -> String {
        switch column {
        case .name: name
        case .price: "\(price)"
        case .currency: currency
        case .billed: hasCharges ? cycle.rawValue : SubscriptionSheet.noCharges
        case .firstPayment: firstCharge.text
        case .endDate: endDate?.text ?? ""
        case .category: category?.rawValue ?? ""
        case .label: badge ?? ""
        case .aiLimits: usage?.rawValue ?? ""
        case .toolLocation: toolLocation ?? ""
        case .account: signIn ?? ""
        case .warnBelow: warnBelow.map { "\($0)" } ?? ""
        case .clock: clock == .fiveHour ? "" : clock.rawValue
        case .limitGroups: limitGroups.joined(separator: " ")
        case .appID: appID.map(String.init) ?? ""
        case .paid: markedDays(isPaid: true)
        case .unpaid: markedDays(isPaid: false)
        case .id: id.uuidString
        }
    }

    private func markedDays(isPaid: Bool) -> String {
        paymentMarks.filter { $0.isPaid == isPaid }.map(\.day.text).joined(separator: " ")
    }
}
