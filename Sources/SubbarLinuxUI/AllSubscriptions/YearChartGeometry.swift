import Foundation
import SubbarCore

enum YearChartGeometry {
    static let height = 104.0
    static let labelBand = 18.0
    static let columnSpacing = 5.0
    static let barLimit = 62.0
    static let minimumBar = 2.0

    static func barBottom() -> Double {
        height - labelBand
    }

    static func barHeight(for amount: Decimal, peak: Decimal) -> Double {
        let ratio = NSDecimalNumber(decimal: amount / max(peak, 1)).doubleValue
        return max(minimumBar, barLimit * ratio)
    }

    static func columnWidth(width: Double, count: Int) -> Double {
        (width - columnSpacing * Double(count - 1)) / Double(count)
    }

    static func columnX(_ index: Int, width: Double, count: Int) -> Double {
        Double(index) * (columnWidth(width: width, count: count) + columnSpacing)
    }

    static func index(atX x: Double, width: Double, count: Int) -> Int? {
        guard width > 0, count > 0 else { return nil }
        let index = Int(x / width * Double(count))
        return min(max(index, 0), count - 1)
    }

    static func highestIndex(_ months: [YearForecast.Month]) -> Int? {
        months.indices.max { months[$0].amount < months[$1].amount }
    }
}
