import CGtk
import Foundation

@MainActor
public enum IconSearch {
    @discardableResult
    public static func addFolder(_ folder: URL) -> Bool {
        guard let display = gdk_display_get_default() else { return false }
        let theme = gtk_icon_theme_get_for_display(display)
        folder.path.withCString { gtk_icon_theme_add_search_path(theme, $0) }
        return true
    }
}
