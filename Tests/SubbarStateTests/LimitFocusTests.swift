import Foundation
import Testing
@testable import SubbarState

@MainActor
@Suite struct LimitFocusTests {
    private let pause = Duration.milliseconds(400)

    private func settle(until condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(20)) }
    }

    @Test func aRestingPointerOpensAPlanAndLeavingClosesIt() async throws {
        let focus = LimitFocus(), plan = UUID()
        focus.pointerMoved(to: plan)
        #expect(focus.plan == nil)
        try await settle { focus.plan == plan }
        #expect(focus.plan == plan)
        focus.pointerMoved(to: nil)
        try await settle { focus.plan == nil }
        #expect(focus.plan == nil)
    }

    @Test func aPointerThatPassesByOpensNothing() async throws {
        let focus = LimitFocus()
        for _ in 0..<5 { focus.pointerMoved(to: UUID()) }
        focus.pointerMoved(to: nil)
        try await Task.sleep(for: pause)
        #expect(focus.plan == nil)
    }

    @Test func comingBackKeepsThePlanOpen() async throws {
        let focus = LimitFocus(), plan = UUID()
        focus.pointerMoved(to: plan)
        try await settle { focus.plan == plan }
        focus.pointerMoved(to: nil)
        focus.pointerMoved(to: plan)
        try await Task.sleep(for: pause)
        #expect(focus.plan == plan)
    }
}
