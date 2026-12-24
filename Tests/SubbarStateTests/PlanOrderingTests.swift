import SubbarCore
import Testing
@testable import SubbarState

@Suite struct PlanOrderingTests {
    private let converter = CurrencyConverter(main: "USD", rates: nil)
    private let today = CalendarDay(year: 2025, month: 3, day: 1)

    @Test func plansSortByYearAheadThenName() {
        let subscriptions = [
            Subscription(name: "Zed", price: 10, currency: "USD", cycle: .monthly, firstCharge: CalendarDay(year: 2025, month: 1, day: 1)),
            Subscription(name: "Mid", price: 1000, currency: "USD", cycle: .yearly, firstCharge: CalendarDay(year: 2025, month: 6, day: 1)),
            Subscription(name: "Alpha", price: 10, currency: "USD", cycle: .monthly, firstCharge: CalendarDay(year: 2025, month: 1, day: 1)),
        ]
        let names = PlanOrdering.plans(subscriptions, today: today, converter: converter)
            .map(\.subscription.name)
        #expect(names == ["Mid", "Alpha", "Zed"])
    }

    @Test func detailSaysEndedWhenNoChargeRemains() {
        let ended = Subscription(
            name: "Old", price: 5, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2020, month: 1, day: 1), endDate: CalendarDay(year: 2020, month: 6, day: 1))
        #expect(PlanOrdering.detail(for: ended, today: today) == "Ended")
    }

    @Test func detailNamesCycleAndNextCharge() {
        let monthly = Subscription(
            name: "Live", price: 5, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2025, month: 3, day: 10))
        #expect(PlanOrdering.detail(for: monthly, today: today).hasPrefix("Monthly · "))
    }
}
