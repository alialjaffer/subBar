import CGtk
import GtkKit

extension Widget {
    @MainActor
    @discardableResult
    public func cssClass(_ name: String, enabled: Bool) -> Self {
        if enabled {
            _ = css(name)
        } else {
            name.withCString { gtk_widget_remove_css_class(pointer, $0) }
        }
        return self
    }
}
