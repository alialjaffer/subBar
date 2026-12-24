import Foundation
import SubbarCore

struct SubscriptionDraft {
    var name: String
    var badge: String {
        didSet { if badge.count > Subscription.badgeLimit { badge = String(badge.prefix(Subscription.badgeLimit)) } }
    }
    var price: Decimal?
    var currency: String
    var cycle: BillingCycle
    var firstCharge: Date
    var toolLocation: String
    private(set) var appID: Int?
    private(set) var listing: AppListing?
    private(set) var usage: UsageProvider?

    private let id: UUID
    private var hasChosenIcon: Bool
    private var hasChosenUsage: Bool

    init(_ subscription: Subscription?, today: CalendarDay, mainCurrency: String) {
        id = subscription?.id ?? UUID()
        name = subscription?.name ?? ""
        badge = subscription?.badge ?? ""
        price = subscription?.price
        currency = subscription?.currency ?? mainCurrency
        cycle = subscription?.cycle ?? .monthly
        firstCharge = (subscription?.firstCharge ?? today).date()
        toolLocation = subscription?.toolLocation ?? ""
        appID = subscription?.appID
        usage = subscription?.usage
        hasChosenIcon = subscription != nil
        hasChosenUsage = subscription != nil
    }

    var usageAccount: UsageAccount? {
        usage.map { UsageAccount(provider: $0, location: toolLocation.trimmed.nilIfEmpty) }
    }

    var subscription: Subscription? {
        guard let name = name.trimmed.nilIfEmpty, let price, price >= 0 else { return nil }
        return Subscription(
            id: id, name: name, badge: badge.trimmed.nilIfEmpty, price: price, currency: currency,
            cycle: cycle, firstCharge: CalendarDay(firstCharge), appID: appID, usage: usage,
            toolLocation: usageAccount?.location)
    }

    mutating func choose(_ listing: AppListing?) {
        hasChosenIcon = true
        setIcon(listing)
        if name.trimmed.isEmpty, let listing { name = listing.brandName }
    }

    mutating func suggest(from results: [AppListing]) {
        guard !hasChosenIcon else { return }
        let provider = UsageProvider.matching(name)
        setIcon(results.first { listing in
            provider.map { $0.appID == listing.id } ?? listing.isExactMatch(for: name)
        })
    }

    mutating func choose(_ usage: UsageProvider?) {
        hasChosenUsage = true
        setUsage(usage)
    }

    mutating func suggestUsage() {
        guard !hasChosenUsage else { return }
        setUsage(UsageProvider.matching(name))
    }

    private mutating func setUsage(_ usage: UsageProvider?) {
        guard usage != self.usage else { return }
        self.usage = usage
        toolLocation = ""
    }

    private mutating func setIcon(_ listing: AppListing?) {
        self.listing = listing
        appID = listing?.id
    }
}

extension String {
    fileprivate var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    fileprivate var nilIfEmpty: String? { isEmpty ? nil : self }
}
