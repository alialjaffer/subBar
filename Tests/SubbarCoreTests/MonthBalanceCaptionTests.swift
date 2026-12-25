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

    @Test func staleRatesDateAppearsOnlyWhenAStaleRateWasUsed() {
        let fetchedAt = CalendarDay(year: 2026, month: 12, day: 20).date(timeZone: .gmt)
        let rates = ExchangeRates(fetchedAt: fetchedAt, perDollar: ["SAR": Decimal(string: "3.75")!])
        let converter = CurrencyConverter(main: "SAR", rates: rates)
        let staleNow = fetchedAt + 86_400
        let freshNow = fetchedAt + 3600
        let dateLabel = CalendarDay(year: 2026, month: 12, day: 20).mediumLabel

        let foreign = MonthBalance(
            [item(5, "USD", 9)].charges(in: december), in: december,
            today: CalendarDay(year: 2026, month: 12, day: 1), using: converter)
        #expect(
            MonthBalanceCaption.caption(foreign, format: format, currency: "SAR", now: freshNow, timeZone: .gmt)
                == "Due in December")
        #expect(
            MonthBalanceCaption.caption(foreign, format: format, currency: "SAR", now: staleNow, timeZone: .gmt)
                == "Due in December, rates from \(dateLabel)")

        let sameCurrency = MonthBalance(
            [item(10, "SAR", 5)].charges(in: december), in: december,
            today: CalendarDay(year: 2026, month: 12, day: 1), using: converter)
        #expect(
            MonthBalanceCaption.caption(sameCurrency, format: format, currency: "SAR", now: staleNow, timeZone: .gmt)
                == "Due in December")

        let missingQuote = MonthBalance(
            [item(5, "XYZ", 9)].charges(in: december), in: december,
            today: CalendarDay(year: 2026, month: 12, day: 1), using: converter)
        #expect(
            MonthBalanceCaption.caption(missingQuote, format: format, currency: "SAR", now: staleNow, timeZone: .gmt)
                == "Due in December, without 1 in other currencies")

        let mixed = MonthBalance(
            [item(5, "USD", 9), item(5, "XYZ", 10)].charges(in: december), in: december,
            today: CalendarDay(year: 2026, month: 12, day: 1), using: converter)
        #expect(
            MonthBalanceCaption.caption(mixed, format: format, currency: "SAR", now: staleNow, timeZone: .gmt)
                == "Due in December, without 1 in other currencies, rates from \(dateLabel)")
    }
}
