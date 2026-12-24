import CGtk
import Foundation
import GtkKit
import SubbarCore
@testable import SubbarLinuxUI
import SubbarState

let editorTestDay = CalendarDay(year: 2026, month: 11, day: 3)

@MainActor private var editorGtkReady = false

@MainActor func ensureEditorGtk() {
    if !editorGtkReady {
        gtk_init()
        editorGtkReady = true
    }
}

final class MemoryRepository: SubscriptionRepository {
    func load() throws -> [Subscription] { [] }
    func save(_ subscriptions: [Subscription]) throws {}
}

final class MemorySecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

struct FixtureCatalog: AppCatalog {
    func search(_ term: String) async throws -> [AppListing] {
        [AppListing(id: 7001, title: "Streamline: Movies", seller: "Sample", artwork: URL(filePath: "/dev/null"))]
    }

    func listings(for ids: Set<Int>) async throws -> [AppListing] {
        ids.sorted().map { AppListing(id: $0, title: "Sample \($0)", seller: "Sample", artwork: URL(filePath: "/dev/null")) }
    }

    func artwork(at url: URL) async throws -> Data {
        Data()
    }
}

struct FixtureUsage: UsageSource {
    func report() async throws -> UsageReport { throw UsageError.unavailable }
}

@MainActor
func makeEditorContext(subscriptions: Int = 0) -> AppContext {
    let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-editor-tests-\(UUID().uuidString)")
    let suite = "subbar-editor-tests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite) ?? .standard
    let store = SubscriptionStore(repository: MemoryRepository(), secrets: MemorySecrets())
    for index in 0..<subscriptions {
        store.save(Subscription(
            name: "Service \(index)", price: Decimal(index % 40) + 1, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 1 + index % 12, day: 1 + index % 27),
            appID: index % 3 == 0 ? 8000 + index : nil))
    }
    return AppContext(
        store: store,
        icons: IconLibrary(catalog: FixtureCatalog(), cache: IconCache(folder: folder, catalog: FixtureCatalog())),
        usage: UsageMonitor { _ in FixtureUsage() },
        currency: CurrencyModel(cache: ExchangeRateCache(), defaults: defaults, detected: "USD"),
        themes: ThemeModel(library: ThemeLibrary(stockFolder: folder, customFolder: folder), defaults: defaults),
        updates: UpdateModel(checkout: nil))
}

@MainActor
func editorTestScreen(_ context: AppContext, _ subscription: Subscription? = nil) -> EditorScreen {
    EditorScreen(
        subscription: subscription, day: editorTestDay, mainCurrency: "USD", context: context,
        bundledHelper: URL(filePath: "/nonexistent/subbar-statusline"),
        onSave: { _, _ in }, onDelete: { _ in }, onClose: {})
}

@MainActor
func makeEditorModel(_ subscription: Subscription? = nil) -> EditorModel {
    ensureEditorGtk()
    return EditorModel(subscription: subscription, day: editorTestDay, mainCurrency: "USD", context: makeEditorContext())
}
