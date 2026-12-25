import Foundation
import Testing
@testable import SubbarState
#if canImport(CoreGraphics)
import CoreGraphics
#endif

@Suite struct DayCardLayoutTests {
    private static let calendar = CGRect(x: 22, y: 140, width: 316, height: 309)

    private static func day(row: Int, column: Int) -> CGPoint {
        CGPoint(x: 22 + 14 + (CGFloat(column) + 0.5) * 41.14, y: 140 + 81 + (CGFloat(row) + 0.5) * 36)
    }

    @Test(arguments: [CGFloat(473), 550, 690, 860], [2, 3, 4, 5, 8, 30])
    func theCardStaysInsideThePanel(height: CGFloat, count: Int) {
        for row in 0..<6 {
            for column in 0..<7 {
                let day = Self.day(row: row, column: column)
                let layout = DayCardLayout(day: day, calendar: Self.calendar, height: height, count: count)
                #expect(layout.frame.minY >= Self.calendar.minY - 14)
                #expect(layout.frame.maxY <= height - 10)
                #expect(layout.frame.maxY < day.y - 19 || layout.frame.minY > day.y + 19)
                #expect(layout.rowsHeight >= DayCardLayout.rowHeight * 1.5)
            }
        }
    }

    @Test func longDaysShowHalfARow() {
        let layout = DayCardLayout(day: Self.day(row: 4, column: 0), calendar: Self.calendar, height: 690, count: 8)
        #expect(layout.rowsHeight == 4.5 * DayCardLayout.rowHeight)
        #expect(layout.scrolls(count: 8))
    }

    @Test func fourSubscriptionsNeedNoScrollingInATallPanel() {
        for row in 0..<6 {
            let layout = DayCardLayout(day: Self.day(row: row, column: 3), calendar: Self.calendar, height: 690, count: 4)
            #expect(!layout.scrolls(count: 4))
        }
    }

    @Test(arguments: 0..<7)
    func theOutlineIsOneClosedLine(column: Int) {
        for row in [0, 5] {
            let layout = DayCardLayout(
                day: Self.day(row: row, column: column), calendar: Self.calendar, height: 690, count: 3)
            let steps = layout.outline(corner: 16)
            guard case .move(let start) = steps.first, case .line(let end) = steps.last else {
                Issue.record("The outline has no start or end")
                return
            }
            #expect(start == end)
        }
    }
}
