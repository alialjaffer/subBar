import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
import SubbarLinuxUI
import SubbarState

struct EditorPreviewCatalog: AppCatalog {
    private static let listings = [
        AppListing(id: 9001, title: "Streamline: Movies", seller: "Sample Studio", artwork: URL(filePath: "/dev/null")),
        AppListing(id: 9002, title: "Streamline Kids", seller: "Sample Studio", artwork: URL(filePath: "/dev/null")),
        AppListing(id: 9003, title: "Pocket Notes - Notes", seller: "Sample Labs", artwork: URL(filePath: "/dev/null")),
    ]

    func search(_ term: String) async throws -> [AppListing] {
        Self.listings
    }

    func listings(for ids: Set<Int>) async throws -> [AppListing] {
        ids.sorted().map { AppListing(id: $0, title: "Sample app \($0 % 100)", seller: "Sample", artwork: URL(filePath: "/dev/null")) }
    }

    func artwork(at url: URL) async throws -> Data {
        Data()
    }
}

func log(_ message: String) {
    FileHandle.standardError.write(Data("editor-preview: \(message)\n".utf8))
}

@MainActor
enum EditorPreview {
    static func build(_ context: AppContext) -> Widget {
        let catalog = EditorPreviewCatalog()
        let cache = IconCache(
            folder: FileManager.default.temporaryDirectory.appending(path: "subbar-editor-preview-icons"),
            catalog: catalog)
        let editing = AppContext(
            store: context.store,
            icons: IconLibrary(catalog: catalog, cache: cache),
            usage: context.usage,
            currency: context.currency,
            themes: context.themes,
            updates: context.updates)
        editing.prefersDark = context.prefersDark
        let subscription = Subscription(
            name: "Streamline", badge: "STR", price: 12.99, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 11, day: 3))
        return EditorScreen(
            subscription: subscription,
            day: CalendarDay(year: 2026, month: 11, day: 3),
            mainCurrency: "USD",
            context: editing,
            bundledHelper: AppFolder.current.helper,
            onChange: { changed in log("changed \(changed)") },
            onSave: { subscription, key in log("saved \(subscription.name) \(subscription.price) key \(key ?? "none")") },
            onDelete: { _ in log("deleted") },
            onClose: { log("closed") })
    }
}
