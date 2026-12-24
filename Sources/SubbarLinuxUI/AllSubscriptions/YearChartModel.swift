import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
final class YearChartModel {
    let months: [YearForecast.Month]
    let highest: Int?
    let peak: Decimal
    let amountTexts: [String]
    private(set) var hovered: Int?

    init(months: [YearForecast.Month], amountTexts: [String]) {
        self.months = months
        self.amountTexts = amountTexts
        highest = YearChartGeometry.highestIndex(months)
        peak = max(months.map(\.amount).max() ?? 1, 1)
    }

    var marked: Int? { hovered ?? highest }

    func hover(x: Double, width: Double) {
        hovered = YearChartGeometry.index(atX: x, width: width, count: months.count)
    }

    func leave() {
        hovered = nil
    }
}
