import CGtk
import GtkKit

@MainActor
private final class PointerHandler {
    let pointer: UnsafeMutablePointer<GtkWidget>
    let move: @MainActor (Double, Double) -> Void
    let leave: @MainActor () -> Void

    init(
        pointer: UnsafeMutablePointer<GtkWidget>,
        move: @escaping @MainActor (Double, Double) -> Void,
        leave: @escaping @MainActor () -> Void
    ) {
        self.pointer = pointer
        self.move = move
        self.leave = leave
    }
}

private let pointerMoved: @convention(c) (UnsafeMutableRawPointer?, Double, Double, UnsafeMutableRawPointer?) -> Void = {
    _, x, _, data in
    guard let data else { return }
    let handler = Unmanaged<PointerHandler>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        handler.move(x, Double(gtk_widget_get_width(handler.pointer)))
    }
}

private let pointerLeft: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void = { _, data in
    guard let data else { return }
    let handler = Unmanaged<PointerHandler>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        handler.leave()
    }
}

@MainActor
enum PointerMotion {
    static func track(
        _ widget: Widget,
        move: @escaping @MainActor (_ x: Double, _ width: Double) -> Void,
        leave: @escaping @MainActor () -> Void
    ) {
        let handler = PointerHandler(pointer: widget.pointer, move: move, leave: leave)
        widget.keep(handler)
        guard let controller = gtk_event_controller_motion_new() else { return }
        let data = Unmanaged.passUnretained(handler).toOpaque()
        let flags = GConnectFlags(rawValue: 0)
        g_signal_connect_data(
            UnsafeMutableRawPointer(controller), "motion",
            unsafeBitCast(pointerMoved, to: GCallback.self), data, nil, flags)
        g_signal_connect_data(
            UnsafeMutableRawPointer(controller), "leave",
            unsafeBitCast(pointerLeft, to: GCallback.self), data, nil, flags)
        gtk_widget_add_controller(widget.pointer, controller)
    }
}
