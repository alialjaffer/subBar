import Foundation
@testable import SubbarCore
@testable import SubbarLinuxUI
import XCTest

private func yearMonths(_ amounts: [Decimal]) -> [YearForecast.Month] {
    amounts.enumerated().map { index, amount in
        YearForecast.Month(month: CalendarMonth(year: 2025, month: index + 1), amount: amount)
    }
}

final class ListsYearChartTests: XCTestCase {

    func testBarHeightIsClampedBetweenMinimumAndLimit() {
        XCTAssertEqual(YearChartGeometry.barHeight(for: 0, peak: 100), 2)
        XCTAssertEqual(YearChartGeometry.barHeight(for: 100, peak: 100), 62)
        XCTAssertEqual(YearChartGeometry.barHeight(for: 50, peak: 100), 31)
    }

    func testIndexAtPointerClampsToTheChart() {
        XCTAssertEqual(YearChartGeometry.index(atX: 0, width: 100, count: 12), 0)
        XCTAssertEqual(YearChartGeometry.index(atX: 99.9, width: 100, count: 12), 11)
        XCTAssertEqual(YearChartGeometry.index(atX: 100, width: 100, count: 12), 11)
        XCTAssertEqual(YearChartGeometry.index(atX: -5, width: 100, count: 12), 0)
        XCTAssertNil(YearChartGeometry.index(atX: 5, width: 0, count: 12))
    }

    func testHighestIsTheFirstMaximum() {
        XCTAssertEqual(YearChartGeometry.highestIndex(yearMonths([1, 5, 5, 2])), 1)
    }

    func testMarkedMonthFollowsHoverAndFallsBackToHighest() {
        MainActor.assumeIsolated {
            let amounts: [Decimal] = [1, 2, 9, 4, 0, 0, 0, 0, 0, 0, 0, 0]
            let model = YearChartModel(months: yearMonths(amounts), amountTexts: Array(repeating: "", count: 12))
            XCTAssertEqual(model.marked, 2)
            model.hover(x: 5, width: 120)
            XCTAssertEqual(model.marked, 0)
            model.leave()
            XCTAssertEqual(model.marked, 2)
        }
    }

    func testColumnWidthLeavesRoomForSpacing() {
        let width = YearChartGeometry.columnWidth(width: 170, count: 12)
        XCTAssertEqual(width, (170 - 5 * 11) / 12, accuracy: 0.0001)
    }
}
