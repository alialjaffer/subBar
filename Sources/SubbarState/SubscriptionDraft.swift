import Foundation
import SubbarCore

package struct SubscriptionDraft {
    package enum Kind: Hashable { case subscription, usage }

    package private(set) var kind: Kind
    package private(set) var hasCharges: Bool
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
    package private(set) var limitGroups: [String]
    package var warnBelow: Decimal?
    package var apiKey = ""
    package private(set) var appID: Int?
    package private(set) var listing: AppListing?
    package private(set) var usage: UsageProvider?
    package private(set) var category: SubscriptionCategory?

    private let original: Subscription?
    private let id: UUID
    private var hasChosenIcon: Bool
    private var hasChosenCharges: Bool
    private var hasChosenCategory: Bool

    package init(_ subscription: Subscription?, day: CalendarDay, mainCurrency: String) {
        original = subscription
        id = subscription?.id ?? UUID()
        name = subscription?.name ?? ""
        badge = subscription?.badge ?? ""
        price = subscription.flatMap { $0.hasCharges ? $0.price : nil }
        currency = subscription?.currency ?? mainCurrency
        cycle = subscription?.cycle ?? .monthly
        let first = subscription?.firstCharge ?? day
        firstCharge = first.date()
        hasEndDate = subscription?.endDate != nil
        endDate = (subscription?.endDate ?? first).date()
        toolLocation = subscription?.toolLocation ?? ""
        signIn = subscription?.signIn ?? ""
        clock = subscription?.clock ?? .fiveHour
        limitGroups = subscription?.limitGroups ?? []
        warnBelow = subscription?.warnBelow
        appID = subscription?.appID
        usage = subscription?.usage
        hasChosenIcon = subscription != nil
        hasChosenCharges = subscription != nil
        kind = subscription?.usage == nil ? .subscription : .usage
        hasCharges = subscription?.hasCharges ?? true
        category = subscription?.category
        hasChosenCategory = subscription?.category != nil
    }

    package var suggestedUsage: UsageProvider? {
        kind == .subscription ? UsageProvider.matching(name) : nil
    }

    package var showsCharges: Bool { kind == .subscription || hasCharges }

    package var usageAccount: UsageAccount? {
        guard kind == .usage else { return nil }
        return usage.map {
            UsageAccount(
                provider: $0, location: toolLocation.trimmed.nilIfEmpty, signIn: signIn.trimmed.nilIfEmpty,
                subscriptionID: id)
        }
    }

    package var subscription: Subscription? {
        guard let name = name.trimmed.nilIfEmpty, kind == .subscription || usage != nil else { return nil }
        guard let price = showsCharges ? price : 0, price >= 0 else { return nil }
        var subscription = Subscription(
            id: id, name: name, badge: badge.trimmed.nilIfEmpty, price: price, currency: currency,
            cycle: cycle, firstCharge: CalendarDay(firstCharge),
            endDate: hasEndDate && showsCharges ? CalendarDay(endDate) : nil, appID: appID,
            usage: usageAccount?.provider,
            toolLocation: usageAccount?.location, signIn: usageAccount?.signIn)
        subscription.paymentMarks = original?.paymentMarks ?? []
        subscription.category = category
        subscription.clock = usageAccount == nil ? .fiveHour : clock
        subscription.limitGroups = usageAccount == nil ? [] : limitGroups
        subscription.hasCharges = showsCharges
        subscription.warnBelow = usageAccount == nil ? nil : warnBelow.flatMap { $0 > 0 ? $0 : nil }
        return subscription
    }

    package var isChanged: Bool {
        guard let original else { return !name.isEmpty || price != nil || usage != nil }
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

    package mutating func choose(_ kind: Kind) {
        self.kind = kind
        if kind == .usage, usage == nil, let match = UsageProvider.matching(name) { choose(match) }
        suggestCategory()
    }

    package mutating func choose(_ usage: UsageProvider) {
        guard usage != self.usage else { return }
        let names = [nil, "", self.usage?.profile.planName]
        if names.contains(name) { name = usage.profile.planName }
        if !hasChosenIcon {
            listing = nil
            appID = usage.profile.appID
        }
        if !hasChosenCharges { hasCharges = usage.profile.access != .apiKey }
        self.usage = usage
        toolLocation = ""
        signIn = ""
        clock = .fiveHour
        limitGroups = []
        warnBelow = nil
        apiKey = ""
        suggestCategory()
    }

    package mutating func setHasCharges(_ value: Bool) {
        hasChosenCharges = true
        hasCharges = value
    }

    package func shownGroups(of available: [LimitGroup]) -> [String] {
        UsageReport(groups: available).shown(limitGroups).map(\.id)
    }

    package mutating func toggleGroup(_ id: String, of available: [LimitGroup]) {
        var shown = shownGroups(of: available)
        if let place = shown.firstIndex(of: id) {
            guard shown.count > 1 else { return }
            shown.remove(at: place)
        } else {
            shown = shown.prefix(LimitGroup.mostShown - 1) + [id]
        }
        limitGroups = shown
    }

    package mutating func show(_ listing: AppListing) {
        guard appID == listing.id else { return }
        self.listing = listing
    }

    package mutating func nameChanged() {
        suggestCategory()
    }

    package mutating func choose(_ category: SubscriptionCategory) {
        hasChosenCategory = true
        self.category = category
    }

    private mutating func suggestCategory() {
        guard !hasChosenCategory else { return }
        category = SubscriptionCategory.suggested(name: name, genre: listing?.genre, usage: usageAccount?.provider)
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
