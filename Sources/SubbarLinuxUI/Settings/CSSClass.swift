import CGtk
import GtkKit

@MainActor
func setCSSClass(_ name: String, on enabled: Bool, of widget: Widget?) {
    guard let widget else { return }
    if enabled {
        name.withCString { gtk_widget_add_css_class(widget.pointer, $0) }
    } else {
        name.withCString { gtk_widget_remove_css_class(widget.pointer, $0) }
    }
}
