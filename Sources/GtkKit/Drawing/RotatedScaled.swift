import CGtk

private let poseKey = "gtkkit.pose"

private final class Pose {
    var angle: Double
    var scale: Double

    init(angle: Double, scale: Double) {
        self.angle = angle
        self.scale = scale
    }
}

private func poseRelease(_ data: UnsafeMutableRawPointer?) {
    guard let data else { return }
    Unmanaged<Pose>.fromOpaque(data).release()
}

private func poseMeasure(
    _ widget: UnsafeMutablePointer<GtkWidget>?, _ orientation: GtkOrientation, _ size: Int32,
    _ minimum: UnsafeMutablePointer<Int32>?, _ natural: UnsafeMutablePointer<Int32>?,
    _ minimumBaseline: UnsafeMutablePointer<Int32>?, _ naturalBaseline: UnsafeMutablePointer<Int32>?
) {
    guard let widget, let child = gtk_widget_get_first_child(widget) else { return }
    gtk_widget_measure(child, orientation, size, minimum, natural, minimumBaseline, naturalBaseline)
}

private func poseAllocate(
    _ widget: UnsafeMutablePointer<GtkWidget>?, _ width: Int32, _ height: Int32, _ baseline: Int32
) {
    guard let widget, let child = gtk_widget_get_first_child(widget),
          let data = poseKey.withCString({ gtkkit_get_data(UnsafeMutableRawPointer(widget), $0) })
    else { return }
    let pose = Unmanaged<Pose>.fromOpaque(data).takeUnretainedValue()
    var center = graphene_point_t(x: Float(width) / 2, y: Float(height) / 2)
    var corner = graphene_point_t(x: -center.x, y: -center.y)
    var transform = gsk_transform_translate(nil, &center)
    transform = gsk_transform_rotate(transform, Float(pose.angle))
    transform = gsk_transform_scale(transform, Float(pose.scale), Float(pose.scale))
    transform = gsk_transform_translate(transform, &corner)
    gtk_widget_allocate(child, width, height, -1, transform)
}

@MainActor
public final class RotatedScaled: Widget {
    private static let zoomDuration = 0.2

    private let pose: Pose
    private var zoom: Animation?

    public init(_ child: Widget, angleDegrees: Double = 0, scale: Double = 1) {
        let pose = Pose(angle: angleDegrees, scale: scale)
        let box = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0)!
        self.pose = pose
        super.init(box)
        poseKey.withCString {
            gtkkit_set_data_full(
                UnsafeMutableRawPointer(box), $0, Unmanaged.passRetained(pose).toOpaque(), poseRelease)
        }
        gtk_widget_set_layout_manager(box, gtk_custom_layout_new(nil, poseMeasure, poseAllocate))
        adopt(child)
        gtk_box_append(UnsafeMutableRawPointer(box).assumingMemoryBound(to: GtkBox.self), child.pointer)
    }

    public func setTransform(angleDegrees: Double, scale: Double) {
        pose.angle = angleDegrees
        pose.scale = scale
        gtk_widget_queue_allocate(pointer)
    }

    public func zoom(to target: Double) {
        zoom?.cancel()
        let start = pose.scale
        guard start != target else { return }
        zoom = animate(duration: Self.zoomDuration) { [weak self] progress in
            guard let self else { return }
            let left = progress - 1
            let eased = 1 + 2.7 * left * left * left + 1.7 * left * left
            self.setTransform(angleDegrees: self.pose.angle, scale: start + (target - start) * eased)
        }
    }
}
