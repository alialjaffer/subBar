import Foundation
import Testing
@testable import SubbarCore

@Suite struct MonthBalanceCaptionTests {
    private let december = CalendarMonth(year: 2026, month: 12)
    private let format = MoneyFormat(main: "SAR")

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

    @Test func dueCaptionAndTitleCountTheWholeMonth() {
        let due = balance(on: 1)
        #expect(MonthBalanceCaption.title(due, format: format, currency: "SAR") == format.string(30, in: "SAR"))
        #expect(MonthBalanceCaption.caption(due, format: format, currency: "SAR") == "Due in December")
    }

    @Test func partlyPaidCaptionNamesTheTotal() {
        let partly = balance(on: 6)
        #expect(
            MonthBalanceCaption.caption(partly, format: format, currency: "SAR")
                == "Left of \(format.string(30, in: "SAR")) in December")
    }

    @Test func fullyPaidShowsTheTitleAndPaidCaption() {
        let paid = balance(on: 25)
        #expect(MonthBalanceCaption.title(paid, format: format, currency: "SAR") == "All paid! 😊")
        #expect(
            MonthBalanceCaption.caption(paid, format: format, currency: "SAR")
                == "\(format.string(30, in: "SAR")) paid in December")
    }

    @Test func unconvertedChargesAreCountedInTheCaption() {
        let mixed = balance(on: 1, extra: [item(5, "USD", 9)])
        #expect(MonthBalanceCaption.caption(mixed, format: format, currency: "SAR").hasSuffix(
            ", without 1 in other currencies"))
    }
}
