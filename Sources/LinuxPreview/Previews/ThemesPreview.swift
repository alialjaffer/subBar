import Foundation
import GtkKit
import SubbarLinuxUI
import SubbarState

@MainActor
enum ThemesPreview {
    private static var style: ThemeStyleSync?

    static func sidebar(_ context: AppContext) -> Widget {
        follow(context)
        return ThemeSidebar(
            model: context.themes,
            prefersDark: { context.prefersDark },
            defaults: previewDefaults,
            onClose: {})
    }

    static func editor(_ context: AppContext) -> Widget {
        follow(context)
        if context.themes.draft == nil, let theme = context.themes.selected {
            context.themes.startEditing(theme, in: context.prefersDark ? .dark : .light)
        }
        return ThemeEditor(model: context.themes)
    }

    private static var previewDefaults: UserDefaults {
        UserDefaults(suiteName: "com.subbar.linux-preview") ?? .standard
    }

    private static func follow(_ context: AppContext) {
        guard style == nil else { return }
        let sync = ThemeStyleSync(context: context)
        sync.start()
        style = sync
    }
}
