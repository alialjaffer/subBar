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
    plan: Subscription,
    reading: UsageMonitor.Reading?,
    now: Date,
    context: AppContext
) -> Widget {
    let palette = context.palette
    switch reading {
    case .report(let report):
        let limits = plan.limits(in: report)
        return limits.count > 1
            ? limitComparison(plan: plan, limits: limits, credits: report.credits, now: now, context: context)
            : reportDetails(limits[0], plan: plan, now: now, context: context)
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
private func reportDetails(_ limits: ShownLimits, plan: Subscription, now: Date, context: AppContext) -> Widget {
    let report = limits.report, format = context.currency.format, palette = context.palette
    let blocking = report.blockingMeter(at: now)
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
            let title = limitTitle(meter.window.label)
            let bar = limitBar(for: meter, palette: palette)
            let remaining = limitRemaining(meter)
            let timeLeft = Label(meter.timeLeftLabel(at: now).map { "in \($0)" } ?? "")
                .css("text-10-5", "muted")
                .xalign(1)
            grid.attach(title, column: 0, row: row)
            grid.attach(bar, column: 1, row: row)
            grid.attach(remaining, column: 2, row: row)
            let end = meter == blocking
                ? Box(.horizontal, spacing: 4, children: [
                    timeLeft.hexpand(), reminderButton(plan: plan, limits: limits, reminders: context.reminders),
                ])
                : timeLeft
            grid.attach(end, column: 3, row: row)
        }
        if let credits = report.credits {
            let row = report.meters.count
            attachCredits(credits, to: grid, row: row)
        }
        rows.append(grid)
    }

    return Box(.vertical, spacing: 5, children: rows)
        .hexpand()
        .align(horizontal: .fill, vertical: .center)
}

@MainActor
private func limitComparison(
    plan: Subscription, limits: [ShownLimits], credits: UsageReport.Credits?, now: Date, context: AppContext
) -> Widget {
    let windows = Set(limits.flatMap { $0.report.meters.map(\.window) }).sorted { $0.rawValue < $1.rawValue }
    let grid = Grid(columnSpacing: 7, rowSpacing: 3).hexpand().align(horizontal: .fill, vertical: .center)
    for (index, group) in limits.enumerated() {
        let column = 1 + 2 * index, gap = index == 0 ? 0 : 8
        let name = Label(group.name ?? "")
            .css("text-10-5-semibold")
            .xalign(0)
            .ellipsize(.end)
            .margin(top: 0, leading: gap, bottom: 0, trailing: 0)
        grid.attach(name, column: column, row: 0, width: 2)
        for (line, window) in windows.enumerated() {
            guard let meter = group.report.meters.first(where: { $0.window == window }) else {
                let empty = Label("–").css("text-10-5", "muted").xalign(0)
                    .margin(top: 0, leading: gap, bottom: 0, trailing: 0)
                grid.attach(empty, column: column, row: line + 1, width: 2)
                continue
            }
            let start: Widget
            if meter == group.report.blockingMeter(at: now) {
                start = Box(.horizontal, spacing: 4, children: [
                    Label(meter.timeLeftLabel(at: now) ?? "").css("text-10-5", "muted"),
                    reminderButton(plan: plan, limits: group, reminders: context.reminders),
                ])
                .hexpand()
            } else {
                start = limitBar(for: meter, palette: context.palette)
            }
            grid.attach(start.margin(top: 0, leading: gap, bottom: 0, trailing: 0), column: column, row: line + 1)
            grid.attach(limitRemaining(meter), column: column + 1, row: line + 1)
        }
    }
    for (line, window) in windows.enumerated() {
        grid.attach(limitTitle(window.label), column: 0, row: line + 1)
    }
    if let credits { attachCredits(credits, to: grid, row: windows.count + 1) }
    return grid
}

@MainActor
private func limitTitle(_ text: String) -> Label {
    Label(text).css("text-10-5", "secondary").xalign(0).ellipsize(.end)
}

@MainActor
private func limitBar(for meter: UsageMeter, palette: LinuxPalette?) -> Canvas {
    limitMeterBar(
        fraction: meter.remainingPercent / 100, tint: limitMeterTint(meter.remainingPercent, palette: palette),
        palette: palette)
}

@MainActor
private func limitRemaining(_ meter: UsageMeter) -> Label {
    Label(meter.remainingLabel)
        .css(classes: limitMeterTextClasses(meter.remainingPercent, base: "figure-10-5"))
        .xalign(1)
}

@MainActor
private func attachCredits(_ credits: UsageReport.Credits, to grid: Grid, row: Int) {
    grid.attach(limitTitle("Credits"), column: 0, row: row)
    grid.attach(Label(credits.label).css("figure-10-5").xalign(0), column: 1, row: row)
}

@MainActor
func reminderButton(plan: Subscription, limits: ShownLimits, reminders: ResetReminders) -> Widget {
    Live {
        let isWaiting = reminders.isWaiting(for: limits, of: plan)
        let hint = reminders.hint(for: limits, of: plan)
        let icon = Icon(IconName.bell(isOn: isWaiting).resourceName, pixelSize: 12)
        return Button(child: isWaiting ? icon.css("highlight-icon") : icon) {
            Task { await reminders.toggle(limits, of: plan) }
        }
        .css("button-plain")
        .accessibleLabel("\(limits.name ?? plan.name): \(hint)")
        .tooltip(hint)
        .align(vertical: .center)
    }
}
