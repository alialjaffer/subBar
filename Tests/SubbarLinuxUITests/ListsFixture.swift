import Foundation
import SubbarCore
import SubbarLinuxStyle
import SubbarLinuxUI
import SubbarState

private struct ListsRepository: SubscriptionRepository {
    func load() throws -> [Subscription] { [] }
    func save(_ subscriptions: [Subscription]) throws {}
}

private struct ListsSecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

private struct ListsCatalog: AppCatalog {
    func search(_ term: String) async throws -> [AppListing] { [] }
    func listings(for ids: Set<Int>) async throws -> [AppListing] { [] }
    func artwork(at url: URL) async throws -> Data { Data() }
}

private struct ListsUsage: UsageSource {
    func report() async throws -> UsageReport { throw UsageError.unavailable }
}

enum ListsFixture {
    @MainActor
    static func context() throws -> AppContext {
        let suite = "com.subbar.lists-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        let stock = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Resources/Themes")
        let custom = FileManager.default.temporaryDirectory.appending(path: "lists-tests-\(UUID().uuidString)")
        let library = ThemeLibrary(stockFolder: stock, customFolder: custom)
        let themes = ThemeModel(library: library, defaults: defaults)
        guard let theme = themes.themes.first else { throw ListsFixtureError.noTheme }
        themes.select(theme)
        let cache = IconCache(folder: custom.appending(path: "icons"), catalog: ListsCatalog())
        let context = AppContext(
            store: SubscriptionStore(repository: ListsRepository(), secrets: ListsSecrets()),
            icons: IconLibrary(catalog: ListsCatalog(), cache: cache),
            usage: UsageMonitor { _ in ListsUsage() },
            currency: CurrencyModel(cache: ExchangeRateCache(), defaults: defaults, detected: "USD"),
            themes: themes,
            updates: UpdateModel(checkout: nil))
        return context
    }

    @MainActor
    static func palette(_ context: AppContext) throws -> LinuxPalette {
        guard let palette = context.palette else { throw ListsFixtureError.noTheme }
        return palette
    }

    static func subscriptions(count: Int) -> [Subscription] {
        let cycles: [BillingCycle] = [.monthly, .quarterly, .yearly]
        return (0..<count).map { index in
            Subscription(
                name: "Service \(index)",
                price: Decimal(100 + index * 37) / 10,
                currency: "USD",
                cycle: cycles[index % cycles.count],
                firstCharge: CalendarDay(year: 2021 + index % 4, month: 1 + index % 12, day: 1 + index % 27))
        }
    }

    static let today = CalendarDay(year: 2025, month: 3, day: 1)
}

enum ListsFixtureError: Error {
    case noTheme
}
