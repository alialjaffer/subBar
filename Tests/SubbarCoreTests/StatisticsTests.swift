import Foundation
import Testing
@testable import SubbarCore

@Suite struct StatisticsTests {
    private let today = CalendarDay(year: 2026, month: 12, day: 24)
    private let converter = CurrencyConverter(main: "SAR", rates: nil)

    private func item(
        _ price: Decimal, _ cycle: BillingCycle = .monthly, from year: Int, _ month: Int, _ day: Int,
        _ category: SubscriptionCategory? = nil, currency: String = "SAR"
    ) -> Subscription {
        var item = Subscription(
            name: "A", price: price, currency: currency, cycle: cycle,
            firstCharge: CalendarDay(year: year, month: month, day: day))
        item.category = category
        return item
    }

    @Test func countsEveryPaymentSinceTheStart() {
        #expect(item(1, from: 2026, 1, 5).paidChargeCount(today: today) == 12)
        #expect(item(1, from: 2026, 1, 28).paidChargeCount(today: today) == 11)
        #expect(item(1, .yearly, from: 2022, 3, 1).paidChargeCount(today: today) == 5)
        #expect(item(1, .weekly, from: 2026, 12, 1).paidChargeCount(today: today) == 4)
        #expect(item(1, from: 2027, 2, 1).paidChargeCount(today: today) == 0)
    }

    @Test func respectsMarksAndEndDates() {
        var early = item(1, from: 2026, 11, 28)
        early.setPaid(true, on: CalendarDay(year: 2026, month: 12, day: 28), today: today)
        early.setPaid(false, on: CalendarDay(year: 2026, month: 11, day: 28), today: today)
        #expect(early.paidChargeCount(today: today) == 1)
        var ended = item(1, from: 2026, 1, 5)
        ended.endDate = CalendarDay(year: 2026, month: 3, day: 5)
        #expect(ended.paidChargeCount(today: today) == 3)
    }

    @Test func addsUpCategories() {
        let statistics = SpendingStatistics(
            [
                item(10, from: 2026, 11, 1, .music), item(30, from: 2026, 11, 1, .ai), item(5, from: 2025, 11, 1, .ai),
                item(1, from: 2026, 1, 1), item(9, from: 2026, 1, 1, currency: "XYZ"),
            ], today: today, using: converter)
        func amounts(_ category: SubscriptionCategory) -> SpendingStatistics.Amounts? {
            statistics.categories.first { $0.category == category }?.amounts
        }
        #expect(amounts(.music)?.soFar == 20)
        #expect(amounts(.ai)?.soFar == 130)
        #expect(amounts(.ai)?.perYear == 420)
        #expect(amounts(.other)?.soFar == 12)
        #expect(statistics.total.soFar == 162)
        #expect(statistics.firstPayment == CalendarDay(year: 2025, month: 11, day: 1))
        #expect(statistics.unconvertedCount == 1)
    }

    @Test func suggestsCategories() {
        #expect(SubscriptionCategory.suggested(name: "Claude Max", genre: "Productivity", usage: nil) == .ai)
        #expect(SubscriptionCategory.suggested(name: "iCloud+", genre: nil, usage: nil) == .storage)
        #expect(SubscriptionCategory.suggested(name: "Spotify", genre: "Music", usage: nil) == .music)
        #expect(SubscriptionCategory.suggested(name: "Gym", genre: nil, usage: nil) == nil)
    }

    @Test func monthLengthsMatchTheSystemCalendar() {
        for offset in 0..<4800 {
            let month = CalendarMonth(year: 1800, month: 1).adding(months: offset)
            let expected = Calendar.utcGregorian.range(of: .day, in: .month, for: month.firstDay.date(timeZone: .gmt))!.count
            #expect(month.dayCount == expected)
        }
    }

    @Test func staysFastWithALongHistory() {
        let cycles = BillingCycle.allCases
        let items = (0..<100).map { item(9, cycles[$0 % 4], from: 2016, $0 % 12 + 1, $0 % 28 + 1, .work) }
        let clock = ContinuousClock()
        let time = clock.measure { _ = SpendingStatistics(items, today: today, using: converter) }
        print("BENCHMARK statistics, 100 subscriptions over 10 years: \(time)")
        #expect(time < .milliseconds(500))
    }
}
