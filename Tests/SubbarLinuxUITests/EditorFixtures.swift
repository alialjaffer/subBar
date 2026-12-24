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

let editorTestPNG = Data(
    base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
)!

struct FixtureCatalog: AppCatalog {
    var artworkData = Data()

    func search(_ term: String) async throws -> [AppListing] {
        [AppListing(id: 7001, title: "Streamline: Movies", seller: "Sample", artwork: URL(filePath: "/dev/null"))]
    }

    func listings(for ids: Set<Int>) async throws -> [AppListing] {
        ids.sorted().map { AppListing(id: $0, title: "Sample \($0)", seller: "Sample", artwork: URL(filePath: "/dev/null")) }
    }

    func artwork(at url: URL) async throws -> Data {
        artworkData
    }
}

struct FixtureUsage: UsageSource {
    func report() async throws -> UsageReport { throw UsageError.unavailable }
}

@MainActor
func makeEditorContext(
    subscriptions: Int = 0,
    folder: URL? = nil,
    artworkData: Data = Data()
) -> AppContext {
    let folder = folder ?? FileManager.default.temporaryDirectory.appending(path: "subbar-editor-tests-\(UUID().uuidString)")
    let suite = "subbar-editor-tests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite) ?? .standard
    let store = SubscriptionStore(repository: MemoryRepository(), secrets: MemorySecrets())
    for index in 0..<subscriptions {
        store.save(Subscription(
            name: "Service \(index)", price: Decimal(index % 40) + 1, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 1 + index % 12, day: 1 + index % 27),
            appID: index % 3 == 0 ? 8000 + index : nil))
    }
    let catalog = FixtureCatalog(artworkData: artworkData)
    return AppContext(
        store: store,
        icons: IconLibrary(catalog: catalog, cache: IconCache(folder: folder, catalog: catalog)),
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
