import CGtk
import GtkKit
import SubbarCore

@MainActor
enum WindowBackdrop {
    static func apply(_ backdrop: ThemeStyle.Backdrop, to window: Window) {
        for option in ThemeStyle.Backdrop.allCases {
            "backdrop-\(option.rawValue)".withCString { gtk_widget_remove_css_class(window.pointer, $0) }
        }
        "backdrop-\(backdrop.rawValue)".withCString { gtk_widget_add_css_class(window.pointer, $0) }
    }
}
