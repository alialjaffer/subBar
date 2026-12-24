@MainActor
final class DragHandler {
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
