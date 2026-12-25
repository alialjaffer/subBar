import Foundation
import SubbarCore
import SubbarLinuxUI
import SubbarState

struct PreviewRepository: SubscriptionRepository {
    func load() throws -> [Subscription] { [] }
    func save(_ subscriptions: [Subscription]) throws {}
}

struct PreviewSecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

struct PreviewCatalog: AppCatalog {
    func search(_ term: String) async throws -> [AppListing] { [] }
    func listings(for ids: Set<Int>) async throws -> [AppListing] { [] }
    func artwork(at url: URL) async throws -> Data { Data() }
}

struct PreviewUsage: UsageSource {
    func report() async throws -> UsageReport { throw UsageError.unavailable }
}

@MainActor
func makePreviewContext(library: ThemeLibrary, defaults: UserDefaults, prefersDark: Bool) -> AppContext {
    let store = SubscriptionStore(repository: PreviewRepository(), secrets: PreviewSecrets())
    store.addExamples(in: CalendarDay(.now).calendarMonth)
    let cache = IconCache(folder: FileManager.default.temporaryDirectory.appending(path: "subbar-preview-icons"), catalog: PreviewCatalog())
    let context = AppContext(
        store: store,
        icons: IconLibrary(catalog: PreviewCatalog(), cache: cache),
        usage: UsageMonitor { _ in PreviewUsage() },
        currency: CurrencyModel(cache: ExchangeRateCache(), defaults: defaults, detected: "USD"),
        themes: ThemeModel(library: library, defaults: defaults),
        updates: UpdateModel(checkout: nil), preferences: SettingsPreferences(defaults: defaults))
    context.prefersDark = prefersDark
    return context
}
