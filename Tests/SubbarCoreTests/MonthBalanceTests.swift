import Foundation
import Testing
@testable import SubbarCore

@Suite struct MonthBalanceTests {
    private let december = CalendarMonth(year: 2026, month: 12)

    private func balance(on day: Int, extra: [Subscription] = []) -> MonthBalance {
        let items = [item(10, "SAR", 5), item(20, "SAR", 24)] + extra
        return MonthBalance(
            items.charges(in: december), in: december, today: CalendarDay(year: 2026, month: 12, day: day),
            using: CurrencyConverter(main: "SAR", rates: nil))
    }

    private func item(_ price: Decimal, _ currency: String, _ day: Int) -> Subscription {
        Subscription(
            name: "A", price: price, currency: currency, cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 12, day: day))
    }

    @Test func countsDownAsDaysPass() {
        #expect(balance(on: 1).remaining.amount == 30)
        #expect(!balance(on: 1).isPartlyPaid)
        #expect(balance(on: 6).remaining.amount == 20)
        #expect(balance(on: 6).isPartlyPaid)
    }

    @Test func aChargeIsPaidTheDayAfter() {
        #expect(!balance(on: 24).isFullyPaid)
        #expect(balance(on: 25).isFullyPaid)
        #expect(balance(on: 25, extra: [item(0, "SAR", 28)]).isFullyPaid)
    }

    @Test func unknownPricesAndEmptyMonthsAreNotCelebrated() {
        #expect(!balance(on: 25, extra: [item(5, "XYZ", 28)]).isFullyPaid)
        let empty = MonthBalance(
            [], in: december, today: CalendarDay(year: 2026, month: 12, day: 25),
            using: CurrencyConverter(main: "SAR", rates: nil))
        #expect(!empty.isFullyPaid)
    }
}
