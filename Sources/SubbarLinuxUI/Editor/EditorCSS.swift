import CGtk
import GtkKit

@MainActor
enum EditorCSS {
    static func set(_ name: String, on widget: Widget, _ enabled: Bool) {
        if enabled {
            name.withCString { gtk_widget_add_css_class(widget.pointer, $0) }
        } else {
            name.withCString { gtk_widget_remove_css_class(widget.pointer, $0) }
        }
    }
}
