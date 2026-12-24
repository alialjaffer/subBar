import CGtk

@MainActor
public final class RotatedScaled: Widget {
    private let child: Widget
    private let fixed: UnsafeMutablePointer<GtkFixed>

    public init(_ child: Widget, angleDegrees: Double = 0, scale: Double = 1) {
        self.child = child
        let fixedWidget = gtk_fixed_new()!
        self.fixed = UnsafeMutableRawPointer(fixedWidget).assumingMemoryBound(to: GtkFixed.self)
        super.init(fixedWidget)
        adopt(child)
        gtk_fixed_put(fixed, child.pointer, 0, 0)
        setTransform(angleDegrees: angleDegrees, scale: scale)
    }

    public func setTransform(angleDegrees: Double, scale: Double) {
        var transform: OpaquePointer? = nil
        transform = gsk_transform_scale(transform, Float(scale), Float(scale))
        transform = gsk_transform_rotate(transform, Float(angleDegrees))
        gtk_fixed_set_child_transform(fixed, child.pointer, transform)
        if let transform {
            gsk_transform_unref(transform)
        }
    }
}
