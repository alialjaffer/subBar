import Foundation
import SubbarCore
import SubbarDesign

struct SubscriptionDraft {
    var name: String
    var badge: String {
        didSet { if badge.count > Subscription.badgeLimit { badge = String(badge.prefix(Subscription.badgeLimit)) } }
    }
    var price: Decimal?
    var currency: String
    var cycle: BillingCycle
    var firstCharge: Date {
        didSet { endDate = max(endDate, firstCharge) }
    }
    var hasEndDate: Bool
    var endDate: Date
    var toolLocation: String
    var signIn: String
    var apiKey = ""
    private(set) var appID: Int?
    private(set) var listing: AppListing?
    private(set) var usage: UsageProvider?
    private(set) var category: SubscriptionCategory?

    private let original: Subscription?
    private let id: UUID
    private var hasChosenIcon: Bool
    private var hasChosenUsage: Bool
    private var hasChosenCategory: Bool

    init(_ subscription: Subscription?, day: CalendarDay, mainCurrency: String) {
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
        appID = subscription?.appID
        usage = subscription?.usage
        hasChosenIcon = subscription != nil
        hasChosenUsage = subscription != nil
        category = subscription?.category
        hasChosenCategory = subscription?.category != nil
    }

    var usageAccount: UsageAccount? {
        usage.map {
            UsageAccount(
                provider: $0, location: toolLocation.trimmed.nilIfEmpty, signIn: signIn.trimmed.nilIfEmpty,
                subscriptionID: id)
        }
    }

    var subscription: Subscription? {
        guard let name = name.trimmed.nilIfEmpty, let price, price >= 0 else { return nil }
        var subscription = Subscription(
            id: id, name: name, badge: badge.trimmed.nilIfEmpty, price: price, currency: currency,
            cycle: cycle, firstCharge: CalendarDay(firstCharge),
            endDate: hasEndDate ? CalendarDay(endDate) : nil, appID: appID, usage: usage,
            toolLocation: usageAccount?.location, signIn: usageAccount?.signIn)
        subscription.paymentMarks = original?.paymentMarks ?? []
        subscription.category = category
        return subscription
    }

    var isChanged: Bool {
        guard let original else { return !name.isEmpty || price != nil }
        return subscription != original || newAPIKey != nil
    }

    var newAPIKey: String? { apiKey.trimmed.nilIfEmpty }

    mutating func choose(_ listing: AppListing?) {
        hasChosenIcon = true
        setIcon(listing)
    }

    mutating func suggest(from results: [AppListing]) {
        guard !hasChosenIcon else { return }
        setIcon(results.bestMatch(for: name))
    }

    mutating func choose(_ usage: UsageProvider?) {
        hasChosenUsage = true
        setUsage(usage)
    }

    mutating func choose(_ category: SubscriptionCategory) {
        hasChosenCategory = true
        self.category = category
    }

    private mutating func suggestCategory() {
        guard !hasChosenCategory else { return }
        category = SubscriptionCategory.suggested(name: name, genre: listing?.genre, usage: usage)
    }

    mutating func suggestUsage() {
        defer { suggestCategory() }
        guard !hasChosenUsage else { return }
        setUsage(UsageProvider.matching(name))
    }

    private mutating func setUsage(_ usage: UsageProvider?) {
        guard usage != self.usage else { return }
        self.usage = usage
        toolLocation = ""
        signIn = ""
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
