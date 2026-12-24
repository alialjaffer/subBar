import Foundation
import SubbarCore

package struct SubscriptionDraft {
    package var name: String
    package var badge: String {
        didSet { if badge.count > Subscription.badgeLimit { badge = String(badge.prefix(Subscription.badgeLimit)) } }
    }
    package var price: Decimal?
    package var currency: String
    package var cycle: BillingCycle
    package var firstCharge: Date {
        didSet { endDate = max(endDate, firstCharge) }
    }
    package var hasEndDate: Bool
    package var endDate: Date
    package var toolLocation: String
    package var signIn: String
    package var clock: LimitClock
    package var apiKey = ""
    package private(set) var appID: Int?
    package private(set) var listing: AppListing?
    package private(set) var usage: UsageProvider?
    package private(set) var category: SubscriptionCategory?

    private let original: Subscription?
    private let id: UUID
    private var hasChosenIcon: Bool
    private var hasChosenUsage: Bool
    private var hasChosenCategory: Bool

    package init(_ subscription: Subscription?, day: CalendarDay, mainCurrency: String) {
        original = subscription
        id = subscription?.id ?? UUID()
        name = subscription?.name ?? ""
        badge = subscription?.badge ?? ""
        price = subscription?.price
        currency = subscription?.currency ?? mainCurrency
        cycle = subscription?.cycle ?? .monthly
        let first = subscription?.firstCharge ?? day
        firstCharge = first.date()
        hasEndDate = subscription?.endDate != nil
        endDate = (subscription?.endDate ?? first).date()
        toolLocation = subscription?.toolLocation ?? ""
        signIn = subscription?.signIn ?? ""
        clock = subscription?.clock ?? .fiveHour
        appID = subscription?.appID
        usage = subscription?.usage
        hasChosenIcon = subscription != nil
        hasChosenUsage = subscription != nil
        category = subscription?.category
        hasChosenCategory = subscription?.category != nil
    }

    package var usageAccount: UsageAccount? {
        usage.map {
            UsageAccount(
                provider: $0, location: toolLocation.trimmed.nilIfEmpty, signIn: signIn.trimmed.nilIfEmpty,
                subscriptionID: id)
        }
    }

    package var subscription: Subscription? {
        guard let name = name.trimmed.nilIfEmpty, let price, price >= 0 else { return nil }
        var subscription = Subscription(
            id: id, name: name, badge: badge.trimmed.nilIfEmpty, price: price, currency: currency,
            cycle: cycle, firstCharge: CalendarDay(firstCharge),
            endDate: hasEndDate ? CalendarDay(endDate) : nil, appID: appID, usage: usage,
            toolLocation: usageAccount?.location, signIn: usageAccount?.signIn)
        subscription.paymentMarks = original?.paymentMarks ?? []
        subscription.category = category
        subscription.clock = clock
        return subscription
    }

    package var isChanged: Bool {
        guard let original else { return !name.isEmpty || price != nil }
        return subscription != original || newAPIKey != nil
    }

    package var newAPIKey: String? { apiKey.trimmed.nilIfEmpty }

    package mutating func choose(_ listing: AppListing?) {
        hasChosenIcon = true
        setIcon(listing)
    }

    package mutating func suggest(from results: [AppListing]) {
        guard !hasChosenIcon else { return }
        setIcon(results.bestMatch(for: name))
    }

    package mutating func choose(_ usage: UsageProvider?) {
        hasChosenUsage = true
        setUsage(usage)
    }

    package mutating func choose(_ category: SubscriptionCategory) {
        hasChosenCategory = true
        self.category = category
    }

    private mutating func suggestCategory() {
        guard !hasChosenCategory else { return }
        category = SubscriptionCategory.suggested(name: name, genre: listing?.genre, usage: usage)
    }

    package mutating func suggestUsage() {
        defer { suggestCategory() }
        guard !hasChosenUsage else { return }
        setUsage(UsageProvider.matching(name))
    }

    private mutating func setUsage(_ usage: UsageProvider?) {
        guard usage != self.usage else { return }
        self.usage = usage
        toolLocation = ""
        signIn = ""
        clock = .fiveHour
        apiKey = ""
    }

    private mutating func setIcon(_ listing: AppListing?) {
        self.listing = listing
        appID = listing?.id
        suggestCategory()
    }
}

extension String {
    fileprivate var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    fileprivate var nilIfEmpty: String? { isEmpty ? nil : self }
}
