import Foundation
import Observation
import SubbarCore
import SubbarState

@MainActor
@Observable
final class EditorModel {
    @ObservationIgnored private(set) var draft: SubscriptionDraft
    private(set) var revision = 0
    private(set) var shape: EditorShape
    private(set) var iconQuery = ""
    let context: AppContext
    let isNew: Bool
    let savedProvider: UsageProvider?
    let nameSearch = AppSearch()
    let iconSearch = AppSearch()
    @ObservationIgnored private var nameTask: Task<Void, Never>?
    @ObservationIgnored private var iconTask: Task<Void, Never>?
    @ObservationIgnored private var usageTask: Task<Void, Never>?

    init(subscription: Subscription?, day: CalendarDay, mainCurrency: String, context: AppContext) {
        let draft = SubscriptionDraft(subscription, day: day, mainCurrency: mainCurrency)
        self.draft = draft
        self.context = context
        isNew = subscription == nil
        savedProvider = subscription?.usage
        shape = EditorShape(
            showsDetails: subscription?.usage != nil, kind: draft.kind, usage: draft.usageAccount?.provider,
            hasCharges: draft.hasCharges, suggestedUsage: draft.suggestedUsage, category: draft.category,
            appID: draft.appID, hasEndDate: draft.hasEndDate)
    }

    var suggestions: [AppListing] {
        nameSearch.results.isEmpty ? context.icons.popular : nameSearch.results
    }

    var isChanged: Bool {
        read { $0.isChanged }
    }

    func read<Value>(_ value: (SubscriptionDraft) -> Value) -> Value {
        _ = revision
        return value(draft)
    }

    func edit(_ change: (inout SubscriptionDraft) -> Void) {
        change(&draft)
        revision += 1
        update {
            $0.kind = draft.kind
            $0.usage = draft.usageAccount?.provider
            $0.hasCharges = draft.hasCharges
            $0.suggestedUsage = draft.suggestedUsage
            $0.category = draft.category
            $0.appID = draft.appID
            $0.hasEndDate = draft.hasEndDate
        }
    }

    func update(_ change: (inout EditorShape) -> Void) {
        var next = shape
        change(&next)
        if next != shape { shape = next }
    }

    func changeName(_ name: String) {
        edit {
            $0.name = name
            $0.nameChanged()
        }
        if draft.kind == .subscription {
            startNameSearch(for: name)
        }
    }

    func pick(_ listing: AppListing) {
        edit {
            $0.name = listing.brandName
            $0.nameChanged()
            $0.choose(listing)
        }
        startNameSearch(for: listing.brandName)
    }

    func changeIconQuery(_ query: String) {
        iconQuery = query
        iconTask?.cancel()
        iconTask = Task { [weak self] in
            guard let self else { return }
            await self.iconSearch.update(for: query, in: self.context.icons.catalog)
            guard !Task.isCancelled else { return }
            await self.refreshIcons()
        }
    }

    func chooseListing(_ listing: AppListing?) {
        edit { $0.choose(listing) }
    }

    func chooseKind(_ kind: SubscriptionDraft.Kind) {
        edit { $0.choose(kind) }
        switch kind {
        case .subscription:
            usageTask?.cancel()
            if !draft.name.isEmpty { startNameSearch(for: draft.name) }
        case .usage:
            nameTask?.cancel()
            if let provider = draft.usage { loadUsageListing(for: provider) }
        }
    }

    func chooseUsage(_ provider: UsageProvider?) {
        edit {
            if let provider {
                $0.choose(.usage)
                $0.choose(provider)
            } else {
                $0.choose(.subscription)
            }
        }
        if let provider {
            nameTask?.cancel()
            loadUsageListing(for: provider)
        } else {
            usageTask?.cancel()
        }
    }

    func setHasCharges(_ value: Bool) {
        edit { $0.setHasCharges(value) }
    }

    func chooseClock(_ clock: LimitClock) {
        edit { $0.clock = clock }
    }

    func setWarning(_ amount: Decimal?) {
        edit { $0.warnBelow = amount }
    }

    func chooseCategory(_ category: SubscriptionCategory) {
        edit { $0.choose(category) }
    }

    func toggle(_ drawer: EditorDrawer) {
        update { $0.openDrawer = $0.openDrawer == drawer ? nil : drawer }
    }

    func closeDrawers() {
        update { $0.openDrawer = nil }
    }

    func toggleDetails() {
        update { $0.showsDetails.toggle() }
    }

    var followsTheme: Bool {
        UserDefaults.standard.bool(forKey: PreferenceKey.iconsFollowTheme)
    }

    var firstWeekday: Int {
        UserDefaults.standard.object(forKey: PreferenceKey.firstWeekday) as? Int ?? PreferenceDefault.firstWeekday
    }

    func image(for appID: Int) -> PixelIcon? {
        context.icons.image(for: appID, tint: followsTheme ? context.iconTint : nil)
    }

    private func startNameSearch(for name: String) {
        nameTask?.cancel()
        nameTask = Task { [weak self] in
            guard let self else { return }
            await self.nameSearch.update(for: name, in: self.context.icons.catalog)
            guard !Task.isCancelled else { return }
            self.edit { $0.suggest(from: self.nameSearch.results) }
            await self.refreshIcons()
        }
    }

    private func loadUsageListing(for provider: UsageProvider) {
        guard draft.kind == .usage, draft.listing == nil, let id = provider.profile.appID, draft.appID == id else { return }
        usageTask?.cancel()
        usageTask = Task { [weak self] in
            guard let self else { return }
            let listing = try? await self.context.icons.catalog.listings(for: [id]).first
            guard !Task.isCancelled else { return }
            if let listing {
                self.edit { $0.show(listing) }
            }
            _ = await self.context.icons.load([id])
        }
    }

    private func refreshIcons() async {
        var ids = Set(iconSearch.results.map(\.id))
        ids.formUnion(suggestions.map(\.id))
        if let appID = draft.appID { ids.insert(appID) }
        _ = await context.icons.load(ids)
    }
}
