import Foundation
import SubbarCore
import XCTest
@testable import SubbarLinuxUI

@MainActor
final class OverviewLogicTests: XCTestCase {
    func testChargeDragPayloadRoundTrip() throws {
        let day = CalendarDay(year: 2026, month: 5, day: 3)
        let subscription = Subscription(name: "Net", price: 9, currency: "USD", cycle: .monthly, firstCharge: day)
        let charge = overviewFixtureCharge(subscription, on: day)
        let decoded = ChargeDragPayload.drag(from: ChargeDragPayload.text(for: try XCTUnwrap(charge)))
        XCTAssertEqual(decoded?.subscriptionID, subscription.id)
        XCTAssertEqual(decoded?.day, day)
        XCTAssertNil(ChargeDragPayload.drag(from: "plain text"))
    }

    func testResetCaptionWithoutDate() {
        XCTAssertEqual(resetCaption(nil, now: .now), " ")
    }

    func testResetCaptionWithDate() {
        let now = Date(timeIntervalSince1970: 0)
        XCTAssertTrue(resetCaption(now.addingTimeInterval(7200), now: now).hasPrefix("Resets in "))
    }

    func testChargeListHeightCapsAtFourRows() {
        XCTAssertEqual(chargeListHeight(for: 0), 40)
        XCTAssertEqual(chargeListHeight(for: 9), 40 + 4 * 42)
    }
}
