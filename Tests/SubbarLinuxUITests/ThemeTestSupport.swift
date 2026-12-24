import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarState
@testable import SubbarLinuxUI

private struct ThemeTestRepository: SubscriptionRepository {
    func load() throws -> [Subscription] { [] }
    func save(_ subscriptions: [Subscription]) throws {}
}

private struct ThemeTestSecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

private struct ThemeTestCatalog: AppCatalog {
    func search(_ term: String) async throws -> [AppListing] { [] }
    func listings(for ids: Set<Int>) async throws -> [AppListing] { [] }
    func artwork(at url: URL) async throws -> Data { Data() }
}

private struct ThemeTestUsage: UsageSource {
    func report() async throws -> UsageReport { throw UsageError.unavailable }
}

let themeTestStockFolder = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "Resources/Themes")

@MainActor
final class ThemeTestHarness {
    let root: URL
    let customFolder: URL
    let backdropFolder: URL
    let suite: String
    let defaults: UserDefaults
    let library: ThemeLibrary
    let model: ThemeModel
    let context: AppContext

    init() throws {
        startGtk()
        let id = UUID().uuidString
        root = FileManager.default.temporaryDirectory.appending(path: "subbar-theme-tests-\(id)")
        customFolder = root.appending(path: "custom")
        backdropFolder = root.appending(path: "backdrop")
        try FileManager.default.createDirectory(at: backdropFolder, withIntermediateDirectories: true)
        suite = "com.subbar.tests.themes.\(id)"
        defaults = UserDefaults(suiteName: suite)!
        library = ThemeLibrary(stockFolder: themeTestStockFolder, customFolder: customFolder)
        model = ThemeModel(library: library, defaults: defaults)
        let store = SubscriptionStore(repository: ThemeTestRepository(), secrets: ThemeTestSecrets())
        let cache = IconCache(folder: root.appending(path: "icons"), catalog: ThemeTestCatalog())
        context = AppContext(
            store: store,
            icons: IconLibrary(catalog: ThemeTestCatalog(), cache: cache),
            usage: UsageMonitor { _ in ThemeTestUsage() },
            currency: CurrencyModel(cache: ExchangeRateCache(), defaults: defaults, detected: "USD"),
            themes: model,
            updates: UpdateModel(checkout: nil))
    }

    func writeThemeFile(named fileName: String, content: ThemeContent) throws -> URL {
        let url = root.appending(path: fileName)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(content).write(to: url, options: .atomic)
        return url
    }

    func makeThemeContent(name: String, picture: Data? = nil, mutate: ((inout ThemeContent) -> Void)? = nil) throws -> ThemeContent {
        var content = try XCTUnwrapThemeContent(model.themes.first?.content)
        content.name = name
        content.picture = picture
        mutate?(&content)
        return content
    }

    func backdropFiles() throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: backdropFolder, includingPropertiesForKeys: nil)
    }

    func cleanup() {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: root)
    }
}

private func XCTUnwrapThemeContent(_ content: ThemeContent?) throws -> ThemeContent {
    guard let content else {
        throw NSError(domain: "ThemeTestHarness", code: 1, userInfo: [NSLocalizedDescriptionKey: "No stock theme found"])
    }
    return content
}

@MainActor
func findWidget(
    in root: UnsafeMutablePointer<GtkWidget>,
    matching predicate: (UnsafeMutablePointer<GtkWidget>) -> Bool
) -> UnsafeMutablePointer<GtkWidget>? {
    if predicate(root) { return root }
    var child = gtk_widget_get_first_child(root)
    while let current = child {
        if let match = findWidget(in: current, matching: predicate) {
            return match
        }
        child = gtk_widget_get_next_sibling(current)
    }
    return nil
}

@MainActor
func isWidget(_ widget: UnsafeMutablePointer<GtkWidget>, ofType type: GType) -> Bool {
    g_type_check_instance_is_a(UnsafeMutableRawPointer(widget).assumingMemoryBound(to: GTypeInstance.self), type) != 0
}

@MainActor
func labelText(of widget: UnsafeMutablePointer<GtkWidget>) -> String? {
    guard isWidget(widget, ofType: gtk_label_get_type()),
          let text = gtk_label_get_text(OpaquePointer(widget)) else {
        return nil
    }
    return String(cString: text)
}

@MainActor
func buttonLabel(of widget: UnsafeMutablePointer<GtkWidget>) -> String? {
    guard isWidget(widget, ofType: gtk_button_get_type()),
          let text = gtk_button_get_label(UnsafeMutableRawPointer(widget).assumingMemoryBound(to: GtkButton.self)) else {
        return nil
    }
    return String(cString: text)
}

@MainActor
func hasCSSClass(_ widget: UnsafeMutablePointer<GtkWidget>, _ name: String) -> Bool {
    name.withCString { gtk_widget_has_css_class(widget, $0) != 0 }
}

@MainActor
func clickButton(_ widget: UnsafeMutablePointer<GtkWidget>) {
    var instance = GValue()
    let buttonType = gtk_button_get_type()
    g_value_init(&instance, buttonType)
    g_value_set_object(&instance, UnsafeMutableRawPointer(widget))
    defer { g_value_unset(&instance) }
    var params = [instance]
    let signalID = g_signal_lookup("clicked", buttonType)
    g_signal_emitv(&params, signalID, 0, nil)
}

@MainActor
func hasFileDropTarget(on widget: Widget) -> Bool {
    guard let controllers = gtk_widget_observe_controllers(widget.pointer) else { return false }
    defer { g_object_unref(UnsafeMutableRawPointer(controllers)) }
    let count = g_list_model_get_n_items(controllers)
    let dropType = gtk_drop_target_get_type()
    let fileListType = gdk_file_list_get_type()
    for index in 0..<count {
        guard let item = g_list_model_get_item(controllers, index) else { continue }
        defer { g_object_unref(item) }
        guard g_type_check_instance_is_a(item.assumingMemoryBound(to: GTypeInstance.self), dropType) != 0 else {
            continue
        }
        var typeCount = 0
        guard let types = gtk_drop_target_get_gtypes(OpaquePointer(item), &typeCount) else { continue }
        if (0..<typeCount).contains(where: { types[$0] == fileListType }) {
            return true
        }
    }
    return false
}

@MainActor
func makeSampleJPEG(width: Int32, height: Int32, red: UInt8, green: UInt8, blue: UInt8) throws -> Data {
    let url = FileManager.default.temporaryDirectory.appending(path: "sample-\(UUID().uuidString).png")
    defer { try? FileManager.default.removeItem(at: url) }
    let pixbuf = gdk_pixbuf_new(GDK_COLORSPACE_RGB, 0, 8, width, height)!
    defer { g_object_unref(UnsafeMutableRawPointer(pixbuf)) }
    let strideLen = Int(gdk_pixbuf_get_rowstride(pixbuf))
    let buffer = gdk_pixbuf_get_pixels(pixbuf)!
    for row in 0..<Int(height) {
        for col in 0..<Int(width) {
            let offset = row * strideLen + col * 3
            buffer[offset] = red
            buffer[offset + 1] = green
            buffer[offset + 2] = blue
        }
    }
    var error: UnsafeMutablePointer<GError>? = nil
    guard gdk_pixbuf_savev(pixbuf, url.path, "png", nil, nil, &error) != 0,
          let jpeg = PictureImport.jpeg(from: url) else {
        throw NSError(domain: "ThemeTestHarness", code: 3, userInfo: [NSLocalizedDescriptionKey: "Could not encode JPEG"])
    }
    return jpeg
}
