import Foundation
import Testing
@testable import SubbarCore
@testable import SubbarState

@Suite struct StatisticsPresentationTests {
    private let converter = CurrencyConverter(main: "USD", rates: nil)
    private let today = CalendarDay(year: 2025, month: 3, day: 1)

    private func amounts(soFar: Decimal, perYear: Decimal) -> SpendingStatistics.Amounts {
        SpendingStatistics.Amounts(soFar: soFar, perYear: perYear)
    }

    @Test func rankingDropsZeroAndSortsDescending() {
        let items = [
            amounts(soFar: 0, perYear: 9),
            amounts(soFar: 5, perYear: 1),
            amounts(soFar: 7, perYear: 0),
        ]
        let soFar = StatisticsPresentation.ranked(items, by: { $0 }, .soFar)
        #expect(soFar.map(\.soFar) == [7, 5])
        let yearly = StatisticsPresentation.ranked(items, by: { $0 }, .perYear)
        #expect(yearly.map(\.perYear) == [9, 1])
    }

    @Test func fractionIsRelativeToTheLargest() {
        let largest = amounts(soFar: 200, perYear: 0)
        #expect(StatisticsPresentation.fraction(amounts(soFar: 50, perYear: 0), of: largest, .soFar) == 0.25)
        #expect(StatisticsPresentation.fraction(amounts(soFar: 50, perYear: 0), of: nil, .soFar) == 0)
    }

    @Test func shareIsAPercentOfTheTotal() {
        let total = amounts(soFar: 1000, perYear: 0)
        #expect(StatisticsPresentation.share(amounts(soFar: 230, perYear: 0), of: total, .soFar) == "23%")
        #expect(StatisticsPresentation.share(amounts(soFar: 1, perYear: 0), of: amounts(soFar: 0, perYear: 0), .soFar) == nil)
    }

    @Test func captionForEmptyStatistics() {
        let empty = SpendingStatistics([], today: today, using: converter)
        #expect(StatisticsPresentation.caption(empty, .soFar) == "Nothing paid yet")
        #expect(StatisticsPresentation.caption(empty, .perYear) == "due in the next 12 months")
    }

    @Test func captionNamesTheFirstPayment() {
        let plan = Subscription(
            name: "Old", price: 5, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2024, month: 4, day: 23))
        let statistics = SpendingStatistics([plan], today: today, using: converter)
        #expect(StatisticsPresentation.caption(statistics, .soFar).hasPrefix("paid since "))
    }

    @Test func footnoteCountsUnconvertedPlans() {
        let euro = Subscription(
            name: "Euro", price: 5, currency: "EUR", cycle: .monthly,
            firstCharge: CalendarDay(year: 2025, month: 1, day: 1))
        let statistics = SpendingStatistics([euro], today: today, using: converter)
        #expect(
            StatisticsPresentation.footnote(statistics)
                == "Worked out from today's prices. 1 left out because the exchange rate is missing.")
    }

    @Test func accessibilityLabelSkipsMissingDetail() {
        #expect(StatisticsPresentation.accessibilityLabel(title: "Zwift", value: "$9", detail: nil) == "Zwift, $9")
        #expect(StatisticsPresentation.accessibilityLabel(title: "Music", value: "$9", detail: "19%") == "Music, $9, 19%")
    }
}
