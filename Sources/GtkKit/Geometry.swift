import CGtk
import Foundation

extension Widget {
    @MainActor
    public func frame(in ancestor: Widget) -> CGRect? {
        var bounds = graphene_rect_t()
        guard gtk_widget_compute_bounds(pointer, ancestor.pointer, &bounds) != 0 else { return nil }
        return CGRect(
            x: Double(bounds.origin.x), y: Double(bounds.origin.y),
            width: Double(bounds.size.width), height: Double(bounds.size.height))
    }

    @MainActor
    public var naturalWidth: Int {
        var minimum: Int32 = 0
        var natural: Int32 = 0
        gtk_widget_measure(pointer, GTK_ORIENTATION_HORIZONTAL, -1, &minimum, &natural, nil, nil)
        return Int(natural)
    }
}
