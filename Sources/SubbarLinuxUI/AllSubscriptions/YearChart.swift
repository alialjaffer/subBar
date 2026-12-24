import GtkKit
import SubbarLinuxStyle

@MainActor
func yearChart(model: YearChartModel, palette: LinuxPalette) -> Widget {
    let bars = Canvas { cr, width, _ in
        drawYearChart(cr, model: model, palette: palette, width: width)
    }
    bars.sizeRequest(height: Int(YearChartGeometry.height))
        .hexpand()
        .accessibleLabel("Spending for the next 12 months")
    PointerMotion.track(bars) { [weak bars] x, width in
        model.hover(x: x, width: width)
        bars?.redraw()
    } leave: { [weak bars] in
        model.leave()
        bars?.redraw()
    }
    return bars
}

@MainActor
private func drawYearChart(_ cr: Cairo, model: YearChartModel, palette: LinuxPalette, width: Double) {
    let count = model.months.count
    let column = YearChartGeometry.columnWidth(width: width, count: count)
    let radius = palette.corner(4)
    let marked = model.marked
    let numbers = ChartText.family(palette.style.fonts.numbers)
    let text = ChartText.family(palette.style.fonts.text)
    for (index, month) in model.months.enumerated() {
        let x = YearChartGeometry.columnX(index, width: width, count: count)
        let isMarked = marked == index
        let bar = YearChartGeometry.barHeight(for: month.amount, peak: model.peak)
        let top = YearChartGeometry.barBottom() - bar
        cr.roundedRectangle(x: x, y: top, width: column, height: bar, radius: radius)
        cr.fill(color: RGBA(isMarked ? palette.highlight : palette.border))
        ChartText.draw(
            model.months[index].month.shortName.prefix(1).description, in: cr, family: text, points: 10,
            semibold: false, centerX: x + column / 2, top: YearChartGeometry.barBottom() + 4,
            color: RGBA(isMarked ? palette.text : palette.mutedText))
        if isMarked {
            ChartText.draw(
                model.amountTexts[index], in: cr, family: numbers, points: 10.5, semibold: true,
                centerX: x + column / 2, top: top - YearChartGeometry.labelBand, color: RGBA(palette.text))
        }
    }
}
