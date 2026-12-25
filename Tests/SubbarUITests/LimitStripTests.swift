import CoreGraphics
import Testing
@testable import SubbarUI

@MainActor
@Suite struct LimitStripTests {
    @Test(arguments: [(0, []), (1, [1]), (5, [5]), (6, [3, 3]), (7, [4, 3]), (11, [4, 4, 3])])
    func plansSpreadEvenlyOverRows(count: Int, rows: [Int]) {
        #expect(LimitStrip.rows(of: Array(0..<count)).map(\.count) == rows)
        #expect(LimitStrip.height(for: count) == CGFloat(min(Double(rows.count), 2.4) * 78))
    }
}
