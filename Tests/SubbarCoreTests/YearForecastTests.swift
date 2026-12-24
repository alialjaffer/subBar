import Foundation
import Testing
@testable import SubbarCore

@Suite struct YearForecastTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: year, month: month, day: day)
    }

    private func item(_ price: Decimal, _ cycle: BillingCycle, from first: CalendarDay, until end: CalendarDay? = nil) -> Subscription {
        Subscription(name: "A", price: price, currency: "SAR", cycle: cycle, firstCharge: first, endDate: end)
    }

    @Test func countsWhatIsStillToCome() {
        let today = day(2026, 12, 24)
        let forecast = YearForecast(
            [item(10, .monthly, from: day(2026, 1, 5)), item(100, .yearly, from: day(2026, 2, 9))],
            from: today, using: CurrencyConverter(main: "SAR", rates: nil))
        #expect(forecast.months.count == 12)
        #expect(forecast.months[0].amount == 0)
        #expect(forecast.months[1].amount == 10)
        #expect(forecast.highest?.month == CalendarMonth(year: 2027, month: 2))
        #expect(forecast.total == 220)
    }

    @Test func stopsAtTheEndDate() {
        let instalments = item(250, .monthly, from: day(2026, 12, 28), until: day(2027, 3, 28))
        let forecast = YearForecast(
            [instalments], from: day(2026, 12, 24), using: CurrencyConverter(main: "SAR", rates: nil))
        #expect(forecast.total == 1000)
    }

    @Test func findsTheNextCharge() {
        let today = day(2026, 12, 24)
        #expect(item(1, .monthly, from: day(2026, 1, 24)).nextCharge(from: today) == today)
        #expect(item(1, .yearly, from: day(2020, 12, 23)).nextCharge(from: today) == day(2027, 12, 23))
        #expect(item(1, .monthly, from: day(2026, 1, 5), until: day(2026, 12, 5)).nextCharge(from: today) == nil)
        #expect(item(1, .monthly, from: day(2029, 1, 5)).nextCharge(from: today) == day(2029, 1, 5))
    }
}
