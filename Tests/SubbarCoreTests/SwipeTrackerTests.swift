import Testing
@testable import SubbarCore

@Suite struct SwipeTrackerTests {
    private func swipe(_ steps: [(Double, Double)]) -> [SwipeTracker.Direction] {
        var tracker = SwipeTracker()
        tracker.begin()
        return steps.compactMap { tracker.move(x: $0.0, y: $0.1) }
    }

    @Test func aSwipeFiresOnce() {
        #expect(swipe(Array(repeating: (12, 1), count: 20)) == [.right])
        #expect(swipe(Array(repeating: (-12, 1), count: 20)) == [.left])
    }

    @Test func scrollingAndSmallMovesDoNothing() {
        #expect(swipe(Array(repeating: (2, 14), count: 40)).isEmpty)
        #expect(swipe([(10, 0), (10, 0), (-15, 0)]).isEmpty)
    }

    @Test func verticalTwoFingerScrollNeverFires() {
        #expect(swipe(Array(repeating: (1, 20), count: 60)).isEmpty)
        #expect(swipe(Array(repeating: (-3, -25), count: 40)).isEmpty)
    }

    @Test func horizontalSwipeWithSomeDriftStillFires() {
        #expect(swipe(Array(repeating: (12, 4), count: 20)) == [.right])
    }

    @Test func eachGestureStartsAgain() {
        var tracker = SwipeTracker()
        tracker.begin()
        #expect(tracker.move(x: 60, y: 0) == .right)
        tracker.begin()
        #expect(tracker.move(x: -60, y: 0) == .left)
    }
}
