import Foundation
import SubbarCore
import XCTest
@testable import SubbarLinuxUI

final class OverviewLogicTests: XCTestCase {
    func testChargeDragPayloadRoundTrip() throws {
        try MainActor.assumeIsolated {
            let day = CalendarDay(year: 2026, month: 5, day: 3)
            let subscription = Subscription(name: "Net", price: 9, currency: "USD", cycle: .monthly, firstCharge: day)
            let charge = try XCTUnwrap(overviewFixtureCharge(subscription, on: day))
            let decoded = ChargeDragPayload.drag(from: ChargeDragPayload.text(for: charge))
            XCTAssertEqual(decoded?.subscriptionID, subscription.id)
            XCTAssertEqual(decoded?.day, day)
            XCTAssertNil(ChargeDragPayload.drag(from: "plain text"))
        }
    }

    func testChargeListHeightCapsAtFourRows() {
        MainActor.assumeIsolated {
            XCTAssertEqual(chargeListHeight(for: 0), 40)
            XCTAssertEqual(chargeListHeight(for: 9), 40 + 4 * 42)
        }
    }
}
