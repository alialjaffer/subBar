import SubbarCore
@testable import SubbarLinuxUI
import XCTest

final class ListsPlanOrderingTests: XCTestCase {
    private let converter = CurrencyConverter(main: "USD", rates: nil)

    func testPlansSortByYearAheadThenName() {
        let subscriptions = [
            Subscription(name: "Zed", price: 10, currency: "USD", cycle: .monthly, firstCharge: CalendarDay(year: 2025, month: 1, day: 1)),
            Subscription(name: "Mid", price: 1000, currency: "USD", cycle: .yearly, firstCharge: CalendarDay(year: 2025, month: 6, day: 1)),
            Subscription(name: "Alpha", price: 10, currency: "USD", cycle: .monthly, firstCharge: CalendarDay(year: 2025, month: 1, day: 1)),
        ]
        let names = PlanOrdering.plans(subscriptions, today: ListsFixture.today, converter: converter)
            .map(\.subscription.name)
        XCTAssertEqual(names, ["Mid", "Alpha", "Zed"])
    }

    func testDetailSaysEndedWhenNoChargeRemains() {
        let ended = Subscription(
            name: "Old", price: 5, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2020, month: 1, day: 1), endDate: CalendarDay(year: 2020, month: 6, day: 1))
        XCTAssertEqual(PlanOrdering.detail(for: ended, today: ListsFixture.today), "Ended")
    }

    func testDetailNamesCycleAndNextCharge() {
        let monthly = Subscription(
            name: "Live", price: 5, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2025, month: 3, day: 10))
        XCTAssertTrue(PlanOrdering.detail(for: monthly, today: ListsFixture.today).hasPrefix("Monthly · "))
    }
}
