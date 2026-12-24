import Foundation
@testable import SubbarCore
@testable import SubbarLinuxUI
import XCTest

final class ListsStatisticsTests: XCTestCase {
    private let converter = CurrencyConverter(main: "USD", rates: nil)

    private func amounts(soFar: Decimal, perYear: Decimal) -> SpendingStatistics.Amounts {
        SpendingStatistics.Amounts(soFar: soFar, perYear: perYear)
    }

    func testRankingDropsZeroAndSortsDescending() {
        let items = [
            amounts(soFar: 0, perYear: 9),
            amounts(soFar: 5, perYear: 1),
            amounts(soFar: 7, perYear: 0),
        ]
        let soFar = StatisticsPresentation.ranked(items, by: { $0 }, .soFar)
        XCTAssertEqual(soFar.map(\.soFar), [7, 5])
        let yearly = StatisticsPresentation.ranked(items, by: { $0 }, .perYear)
        XCTAssertEqual(yearly.map(\.perYear), [9, 1])
    }

    func testFractionIsRelativeToTheLargest() {
        let largest = amounts(soFar: 200, perYear: 0)
        XCTAssertEqual(StatisticsPresentation.fraction(amounts(soFar: 50, perYear: 0), of: largest, .soFar), 0.25)
        XCTAssertEqual(StatisticsPresentation.fraction(amounts(soFar: 50, perYear: 0), of: nil, .soFar), 0)
    }

    func testShareIsAPercentOfTheTotal() {
        let total = amounts(soFar: 1000, perYear: 0)
        XCTAssertEqual(StatisticsPresentation.share(amounts(soFar: 230, perYear: 0), of: total, .soFar), "23%")
        XCTAssertNil(StatisticsPresentation.share(amounts(soFar: 1, perYear: 0), of: amounts(soFar: 0, perYear: 0), .soFar))
    }

    func testCaptionForEmptyStatistics() {
        let empty = SpendingStatistics([], today: ListsFixture.today, using: converter)
        XCTAssertEqual(StatisticsPresentation.caption(empty, .soFar), "Nothing paid yet")
        XCTAssertEqual(StatisticsPresentation.caption(empty, .perYear), "due in the next 12 months")
    }

    func testCaptionNamesTheFirstPayment() {
        let plan = Subscription(
            name: "Old", price: 5, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2024, month: 4, day: 23))
        let statistics = SpendingStatistics([plan], today: ListsFixture.today, using: converter)
        XCTAssertTrue(StatisticsPresentation.caption(statistics, .soFar).hasPrefix("paid since "))
    }

    func testFootnoteCountsUnconvertedPlans() {
        let euro = Subscription(
            name: "Euro", price: 5, currency: "EUR", cycle: .monthly,
            firstCharge: CalendarDay(year: 2025, month: 1, day: 1))
        let statistics = SpendingStatistics([euro], today: ListsFixture.today, using: converter)
        XCTAssertEqual(
            StatisticsPresentation.footnote(statistics),
            "Worked out from today's prices. 1 left out because the exchange rate is missing.")
    }

    func testAccessibilityLabelSkipsMissingDetail() {
        XCTAssertEqual(
            StatisticsPresentation.accessibilityLabel(title: "Zwift", value: "$9", detail: nil), "Zwift, $9")
        XCTAssertEqual(
            StatisticsPresentation.accessibilityLabel(title: "Music", value: "$9", detail: "19%"), "Music, $9, 19%")
    }
}
