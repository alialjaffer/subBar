import Foundation
import SubbarCore
import SubbarLinuxUI
import SubbarState

struct OverviewFixtureRepository: SubscriptionRepository {
    let items: [Subscription]

    func load() throws -> [Subscription] { items }
    func save(_ subscriptions: [Subscription]) throws {}
}

struct OverviewFixtureSecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

struct OverviewFixtureCatalog: AppCatalog {
    func search(_ term: String) async throws -> [AppListing] { [] }
    func listings(for ids: Set<Int>) async throws -> [AppListing] { [] }
    func artwork(at url: URL) async throws -> Data { Data() }
}

struct OverviewFixtureUsage: UsageSource {
    func report() async throws -> UsageReport { throw UsageError.unavailable }
}

@MainActor
func overviewFixtureContext(subscriptions: [Subscription]) -> AppContext {
    let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-overview-\(UUID().uuidString)")
    let suite = "com.subbar.overview-tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite) ?? .standard
    let store = SubscriptionStore(repository: OverviewFixtureRepository(items: subscriptions), secrets: OverviewFixtureSecrets())
    return AppContext(
        store: store,
        icons: IconLibrary(catalog: OverviewFixtureCatalog(), cache: IconCache(folder: folder, catalog: OverviewFixtureCatalog())),
        usage: UsageMonitor { _ in OverviewFixtureUsage() },
        currency: CurrencyModel(cache: ExchangeRateCache(), defaults: defaults, detected: "USD"),
        themes: ThemeModel(library: ThemeLibrary(stockFolder: folder), defaults: defaults),
        updates: UpdateModel(checkout: nil))
}

func overviewFixtureSubscriptions(count: Int, firstCharge: CalendarDay) -> [Subscription] {
    (0..<count).map { index in
        let day = min(28, index % 28 + 1)
        return Subscription(
            name: "Service \(index)", price: Decimal(index % 40 + 1), currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: firstCharge.year, month: firstCharge.month, day: day))
    }
}

func overviewFixtureCharge(_ subscription: Subscription, on day: CalendarDay) -> Charge? {
    [subscription].charges(in: day.calendarMonth).first { $0.day == day }
}
