import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxUI
import SubbarState

@MainActor
enum OverviewPreview {
    static func build(_ context: AppContext) -> Widget {
        screen(context)
    }

    static func buildTinted(_ context: AppContext) -> Widget {
        UserDefaults.standard.set(true, forKey: PreferenceKey.iconsFollowTheme)
        return screen(context)
    }

    private static func screen(_ context: AppContext) -> Widget {
        loadPreviewIcons(context)
        return OverviewScreen(
            context: context,
            model: OverviewModel(today: CalendarDay(.now)),
            navigate: { screen in log("navigate \(screen)") },
            toggleSide: { side in log("side \(side)") })
    }

    private static func loadPreviewIcons(_ context: AppContext) {
        let source = URL(filePath: FileManager.default.currentDirectoryPath).appending(path: "Resources/PreviewIcons")
        let cache = FileManager.default.temporaryDirectory.appending(path: "subbar-preview-icons")
        try? FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: source.path)) ?? []
        for name in names where name.hasSuffix(".png") {
            try? FileManager.default.removeItem(at: cache.appending(path: name))
            try? FileManager.default.copyItem(at: source.appending(path: name), to: cache.appending(path: name))
        }
        let ids = Set(context.store.subscriptions.compactMap(\.appID))
        Task { _ = await context.icons.sync(with: ids) }
    }

    private static func log(_ line: String) {
        FileHandle.standardError.write(Data((line + "\n").utf8))
    }
}
