import CGtk
import GtkKit

extension Widget {
    @MainActor
    @discardableResult
    func cssClass(_ name: String, _ enabled: Bool) -> Self {
        if enabled {
            name.withCString { gtk_widget_add_css_class(pointer, $0) }
        } else {
            name.withCString { gtk_widget_remove_css_class(pointer, $0) }
        }
        return self
    }

    @MainActor
    @discardableResult
    func cssClasses(_ names: [String]) -> Self {
        css(classes: names)
    }
}
