import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxUI
import SubbarState

@MainActor private var gtkStarted = false

@MainActor func startGtk() {
    guard !gtkStarted else { return }
    gtk_init()
    Loop.install()
    gtkStarted = true
}

private func quitLoopCallback(_ data: UnsafeMutableRawPointer?) -> Int32 {
    g_main_loop_quit(OpaquePointer(data))
    return 0
}

@MainActor func runMainLoop(milliseconds: UInt32 = 80) {
    let loop = g_main_loop_new(nil, 0)!
    _ = g_timeout_add(milliseconds, quitLoopCallback, UnsafeMutableRawPointer(loop))
    g_main_loop_run(loop)
    g_main_loop_unref(loop)
}

@MainActor func childCount(of widget: Widget) -> Int {
    var count = 0
    var child = gtk_widget_get_first_child(widget.pointer)
    while let current = child {
        count += 1
        child = gtk_widget_get_next_sibling(current)
    }
    return count
}

@MainActor func firstChild(of widget: Widget) -> UnsafeMutablePointer<GtkWidget>? {
    gtk_widget_get_first_child(widget.pointer)
}

struct SettingsTestRepository: SubscriptionRepository {
    func load() throws -> [Subscription] { [] }
    func save(_ subscriptions: [Subscription]) throws {}
}

struct SettingsTestSecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

struct SettingsTestCatalog: AppCatalog {
    func search(_ term: String) async throws -> [AppListing] { [] }
    func listings(for ids: Set<Int>) async throws -> [AppListing] { [] }
    func artwork(at url: URL) async throws -> Data { Data() }
}

struct SettingsTestUsage: UsageSource {
    func report() async throws -> UsageReport { throw UsageError.unavailable }
}

@MainActor
func makeSettingsContext(subscriptions: Int, defaults: UserDefaults) -> AppContext {
    let store = SubscriptionStore(repository: SettingsTestRepository(), secrets: SettingsTestSecrets())
    let day = CalendarDay(.now)
    for index in 0..<subscriptions {
        store.save(Subscription(
            name: "Service \(index)", price: Decimal(index % 40) + 3, currency: "USD", cycle: .monthly,
            firstCharge: day))
    }
    let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-settings-tests")
    let cache = IconCache(folder: folder, catalog: SettingsTestCatalog())
    return AppContext(
        store: store,
        icons: IconLibrary(catalog: SettingsTestCatalog(), cache: cache),
        usage: UsageMonitor { _ in SettingsTestUsage() },
        currency: CurrencyModel(cache: ExchangeRateCache(), defaults: defaults, detected: "USD"),
        themes: ThemeModel(
            library: ThemeLibrary(stockFolder: folder.appending(path: "stock"), customFolder: folder.appending(path: "custom")),
            defaults: defaults),
        updates: UpdateModel(checkout: nil))
}

func makeSettingsDefaults(_ name: String) -> UserDefaults {
    let suite = "com.subbar.tests.\(name)"
    let defaults = UserDefaults(suiteName: suite) ?? .standard
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

func milliseconds(_ duration: Duration) -> Double {
    Double(duration.components.seconds) * 1000 + Double(duration.components.attoseconds) / 1e15
}
