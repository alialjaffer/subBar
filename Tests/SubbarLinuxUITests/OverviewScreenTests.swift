import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxUI
import SubbarState
import XCTest
@testable import SubbarLinuxUI

@MainActor
final class OverviewScreenTests: XCTestCase {
    private var hasDisplay: Bool { gtk_init_check() != 0 }

    func testBuildsScreenWithTwoHundredSubscriptions() throws {
        guard hasDisplay else { throw XCTSkip("needs a display") }
        let today = CalendarDay(.now)
        let subscriptions = overviewFixtureSubscriptions(count: 200, firstCharge: today)
        let context = overviewFixtureContext(subscriptions: subscriptions)
        let model = OverviewModel(today: today)
        let clock = ContinuousClock()
        var screen: OverviewScreen?
        let elapsed = clock.measure {
            screen = OverviewScreen(context: context, model: model, navigate: { _ in }, toggleSide: { _ in })
        }
        XCTAssertNotNil(screen)
        print("OverviewScreen build with 200 subscriptions: \(elapsed)")
        XCTAssertEqual(context.store.subscriptions.count, 200)
    }

    func testMarkingPaidAndMovingUpdatesStore() throws {
        guard hasDisplay else { throw XCTSkip("needs a display") }
        let today = CalendarDay(year: 2026, month: 5, day: 10)
        let subscription = Subscription(
            name: "Music", price: 10, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 5, day: 3))
        let context = overviewFixtureContext(subscriptions: [subscription])
        let model = OverviewModel(today: today)
        let actions = OverviewActions(context: context, model: model, navigate: { _ in }, toggleSide: { _ in })
        let charge = try XCTUnwrap(overviewFixtureCharge(subscription, on: CalendarDay(year: 2026, month: 5, day: 3)))
        actions.togglePaid(charge)
        let marked = context.store.subscriptions.first { $0.id == subscription.id }
        XCTAssertEqual(marked?.isPaid(on: charge.day, today: today), false)

        let target = CalendarDay(year: 2026, month: 5, day: 20)
        let text = ChargeDragPayload.text(for: charge)
        XCTAssertTrue(actions.drop(text, on: target))
        XCTAssertEqual(model.pendingMove?.to, target)
        actions.confirmMove()
        XCTAssertNil(model.pendingMove)
    }
}
