import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func limitMeterBar(fraction: Double, tint: RGBA, palette: LinuxPalette?) -> Canvas {
    let track = limitSoftTrackColor(palette)
    return Canvas { cr, width, height in
        let clamped = min(max(fraction, 0), 1)
        let radius = min(height, width) / 2
        cr.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: radius)
        cr.fill(color: track)
        let filled = width * clamped
        if filled > 0 {
            cr.roundedRectangle(x: 0, y: 0, width: filled, height: height, radius: min(radius, filled / 2))
            cr.fill(color: tint)
        }
    }
    .sizeRequest(height: 5)
    .hexpand()
    .align(vertical: .center)
}

@MainActor
func limitDetails(
    reading: UsageMonitor.Reading?,
    now: Date,
    currency: CurrencyModel,
    palette: LinuxPalette?
) -> Widget {
    switch reading {
    case .report(let report):
        return reportDetails(report, now: now, format: currency.format, palette: palette)
    case .problem(let message):
        return Label(message)
            .css("text-11-5", "secondary")
            .wrap()
            .lines(3)
            .ellipsize(.end)
            .xalign(0)
            .hexpand()
            .align(horizontal: .fill, vertical: .center)
    case nil:
        return Spinner()
            .spinning()
            .align(horizontal: .start, vertical: .center)
            .hexpand()
    }
}

@MainActor
private func reportDetails(
    _ report: UsageReport,
    now: Date,
    format: MoneyFormat,
    palette: LinuxPalette?
) -> Widget {
    var rows: [Widget] = []
    if let balance = report.balance {
        let amount = format.string(balance.amount, in: balance.currency)
        let classes = balance.amount <= 0 ? ["figure-14", "critical-text"] : ["figure-14"]
        rows.append(Box(.horizontal, children: [
            Label("Balance").css("text-10-5", "secondary").xalign(0).hexpand(),
            Label(amount).css(classes: classes).xalign(1).ellipsize(.end),
        ]))
    }

    if !report.meters.isEmpty || report.credits != nil {
        let grid = Grid(columnSpacing: 8, rowSpacing: 4).hexpand().align(horizontal: .fill)
        for (row, meter) in report.meters.enumerated() {
            let title = Label(meter.window.label)
                .css("text-10-5", "secondary")
                .xalign(0)
                .ellipsize(.end)
            let bar = limitMeterBar(
                fraction: meter.remainingPercent / 100,
                tint: limitMeterTint(meter.remainingPercent, palette: palette),
                palette: palette
            )
            let remaining = Label(meter.remainingLabel)
                .css(classes: limitMeterTextClasses(meter.remainingPercent, base: "figure-10-5"))
                .xalign(1)
            let timeLeft = Label(meter.timeLeftLabel(at: now).map { "in \($0)" } ?? "")
                .css("text-10-5", "muted")
                .xalign(1)
            grid.attach(title, column: 0, row: row)
            grid.attach(bar, column: 1, row: row)
            grid.attach(remaining, column: 2, row: row)
            grid.attach(timeLeft, column: 3, row: row)
        }
        if let credits = report.credits {
            let row = report.meters.count
            let title = Label("Credits").css("text-10-5", "secondary").xalign(0)
            let value = Label(credits.label).css("figure-10-5").xalign(0)
            grid.attach(title, column: 0, row: row)
            grid.attach(value, column: 1, row: row)
        }
        rows.append(grid)
    }

    return Box(.vertical, spacing: 5, children: rows)
        .hexpand()
        .align(horizontal: .fill, vertical: .center)
}
