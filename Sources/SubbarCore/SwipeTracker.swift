import Foundation

public struct SwipeTracker: Sendable {
    public enum Direction: Sendable { case left, right }

    private static let axisDistance = 6.0
    private static let swipeDistance = 40.0

    private var x = 0.0
    private var y = 0.0
    private var hasFired = false
    public private(set) var isHorizontal = false

    public init() {}

    public mutating func begin() {
        self = SwipeTracker()
    }

    public mutating func move(x deltaX: Double, y deltaY: Double) -> Direction? {
        x += deltaX
        y += deltaY
        if !isHorizontal, abs(x) + abs(y) >= Self.axisDistance {
            isHorizontal = abs(x) > abs(y) * 1.5
        }
        guard isHorizontal, !hasFired, abs(x) >= Self.swipeDistance else { return nil }
        hasFired = true
        return x > 0 ? .right : .left
    }
}
