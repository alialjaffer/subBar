import CGtk

private final class CanvasState: @unchecked Sendable {
    let draw: @MainActor (Cairo, Double, Double) -> Void

    init(draw: @escaping @MainActor (Cairo, Double, Double) -> Void) {
        self.draw = draw
    }
}

@MainActor
public final class Canvas: Widget {
    private let state: CanvasState

    public init(_ draw: @escaping @MainActor (Cairo, Double, Double) -> Void) {
        let state = CanvasState(draw: draw)
        self.state = state
        let area = gtk_drawing_area_new()!
        super.init(area)
        keep(state)
        let drawingArea = UnsafeMutableRawPointer(area).assumingMemoryBound(to: GtkDrawingArea.self)
        gtk_drawing_area_set_draw_func(drawingArea, canvasDrawCallback, Unmanaged.passUnretained(state).toOpaque(), nil)
    }

    public func redraw() {
        gtk_widget_queue_draw(pointer)
    }
}

private func canvasDrawCallback(
    _ area: UnsafeMutablePointer<GtkDrawingArea>?,
    _ cr: OpaquePointer?,
    _ width: Int32,
    _ height: Int32,
    _ userData: UnsafeMutableRawPointer?
) {
    guard let cr, let userData else { return }
    let state = Unmanaged<CanvasState>.fromOpaque(userData).takeUnretainedValue()
    nonisolated(unsafe) let context = cr
    MainActor.assumeIsolated {
        state.draw(Cairo(context: context), Double(width), Double(height))
    }
}
