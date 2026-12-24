import CGtk
import GtkKit

@MainActor
private final class DragHandler {
    private var start = (x: 0.0, y: 0.0)
    private let action: @MainActor (Double, Double) -> Void

    init(_ action: @escaping @MainActor (Double, Double) -> Void) {
        self.action = action
    }

    func begin(_ x: Double, _ y: Double) {
        start = (x, y)
        action(x, y)
    }

    func update(_ offsetX: Double, _ offsetY: Double) {
        action(start.x + offsetX, start.y + offsetY)
    }
}

private func dragBeginMarshal(
    _ closure: UnsafeMutablePointer<GClosure>?,
    _ returnValue: UnsafeMutablePointer<GValue>?,
    _ count: UInt32,
    _ params: UnsafePointer<GValue>?,
    _ hint: UnsafeMutableRawPointer?,
    _ data: UnsafeMutableRawPointer?
) {
    guard let closure, let payload = gtkkit_closure_payload(UnsafeMutableRawPointer(closure)), let params else { return }
    let handler = Unmanaged<DragHandler>.fromOpaque(payload).takeUnretainedValue()
    let x = g_value_get_double(params + 1)
    let y = g_value_get_double(params + 2)
    MainActor.assumeIsolated { handler.begin(x, y) }
}

private func dragUpdateMarshal(
    _ closure: UnsafeMutablePointer<GClosure>?,
    _ returnValue: UnsafeMutablePointer<GValue>?,
    _ count: UInt32,
    _ params: UnsafePointer<GValue>?,
    _ hint: UnsafeMutableRawPointer?,
    _ data: UnsafeMutableRawPointer?
) {
    guard let closure, let payload = gtkkit_closure_payload(UnsafeMutableRawPointer(closure)), let params else { return }
    let handler = Unmanaged<DragHandler>.fromOpaque(payload).takeUnretainedValue()
    let x = g_value_get_double(params + 1)
    let y = g_value_get_double(params + 2)
    MainActor.assumeIsolated { handler.update(x, y) }
}

private func releaseHandler(_ data: UnsafeMutableRawPointer?, _ closure: UnsafeMutablePointer<GClosure>?) {
    guard let data else { return }
    Unmanaged<DragHandler>.fromOpaque(data).release()
}

extension Widget {
    @MainActor
    @discardableResult
    public func onPointerDrag(_ action: @escaping @MainActor (Double, Double) -> Void) -> Self {
        guard let gesture = gtk_gesture_drag_new() else { return self }
        let handler = DragHandler(action)
        let raw = UnsafeMutableRawPointer(gesture)
        connectDrag(raw, "drag-begin", dragBeginMarshal, handler)
        connectDrag(raw, "drag-update", dragUpdateMarshal, handler)
        gtkkit_add_controller(pointer, raw)
        return self
    }

    @MainActor
    private func connectDrag(
        _ gesture: UnsafeMutableRawPointer, _ signal: String, _ marshal: GClosureMarshal,
        _ handler: DragHandler
    ) {
        let retained = Unmanaged.passRetained(handler).toOpaque()
        let closure = gtkkit_closure_new(retained, marshal)
        gtkkit_closure_on_finalize(closure, retained, releaseHandler)
        _ = signal.withCString { gtkkit_connect_closure(gesture, $0, closure) }
    }
}
