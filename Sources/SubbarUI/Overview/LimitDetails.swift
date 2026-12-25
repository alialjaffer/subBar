import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct LimitDetails: View {
    let plan: Subscription
    let reading: UsageMonitor.Reading?
    let now: Date
    let isOpen: Bool

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.palette) private var palette

    var body: some View {
        Group {
            switch reading {
            case .report(let report):
                let limits = plan.limits(in: report)
                if limits.count > 1 { comparison(of: limits, credits: report.credits) } else { details(of: limits[0]) }
            case .problem(let message):
                Text(message).themedText(size: 11.5).foregroundStyle(palette.secondaryText).lineLimit(3)
            case nil: ProgressView().controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func details(of limits: ShownLimits) -> some View {
        let report = limits.report, blocking = report.blockingMeter(at: now)
        return VStack(spacing: 5) {
            if let balance = report.balance {
                HStack {
                    Text("Balance").themedText(size: 10.5).foregroundStyle(palette.secondaryText)
                    Spacer()
                    Text(currency.format.string(balance.amount, in: balance.currency))
                        .themedFigure(size: 15)
                        .foregroundStyle(balance.amount <= 0 ? palette.criticalText : palette.text)
                }
            }
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 4) {
                ForEach(Array(report.meters.enumerated()), id: \.offset) { row, meter in
                    GridRow {
                        title(meter.window.label)
                        bar(for: meter, row: row)
                        remaining(meter)
                        HStack(spacing: 4) {
                            timeLeft(meter, prefix: "in ")
                            if meter == blocking { ReminderButton(plan: plan, limits: limits) }
                        }
                        .gridColumnAlignment(.trailing)
                    }
                }
                creditsRow(report.credits)
            }
        }
        .lineLimit(1)
    }

    private func comparison(of limits: [ShownLimits], credits: UsageReport.Credits?) -> some View {
        let windows = Set(limits.flatMap { $0.report.meters.map(\.window) }).sorted { $0.rawValue < $1.rawValue }
        return Grid(alignment: .leading, horizontalSpacing: 7, verticalSpacing: 3) {
            GridRow {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                ForEach(limits) { group in
                    Text(group.name ?? "")
                        .themedText(size: 10.5, weight: .semibold)
                        .minimumScaleFactor(0.7)
                        .padding(.leading, gap(before: group, in: limits))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .gridCellColumns(2)
                }
            }
            ForEach(Array(windows.enumerated()), id: \.element) { row, window in
                GridRow {
                    title(window.label)
                    ForEach(limits) { group in
                        if let meter = group.report.meters.first(where: { $0.window == window }) {
                            Group {
                                if meter == group.report.blockingMeter(at: now) {
                                    HStack(spacing: 4) {
                                        timeLeft(meter)
                                        ReminderButton(plan: plan, limits: group)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                } else {
                                    bar(for: meter, row: row)
                                }
                            }
                            .padding(.leading, gap(before: group, in: limits))
                            remaining(meter)
                        } else {
                            Text("–")
                                .themedText(size: 10.5)
                                .foregroundStyle(palette.mutedText)
                                .padding(.leading, gap(before: group, in: limits))
                                .gridCellColumns(2)
                        }
                    }
                }
            }
            creditsRow(credits)
        }
        .lineLimit(1)
    }

    private func gap(before group: ShownLimits, in limits: [ShownLimits]) -> CGFloat {
        group == limits.first ? 0 : 8
    }

    @ViewBuilder
    private func creditsRow(_ credits: UsageReport.Credits?) -> some View {
        if let credits {
            GridRow {
                title("Credits")
                Text(credits.label)
                    .themedFigure(size: 10.5)
                    .foregroundStyle(palette.text)
                    .contentTransition(.numericText())
            }
        }
    }

    private func title(_ text: String) -> some View {
        Text(text).themedText(size: 10.5).foregroundStyle(palette.secondaryText)
    }

    private func bar(for meter: UsageMeter, row: Int) -> some View {
        MeterBar(
            fraction: isOpen || reduceMotion ? meter.remainingPercent / 100 : 0,
            tint: palette.meterTint(meter.remainingPercent), track: palette.softTrack)
            .animation(isOpen ? Motion.fan.delay(0.08 + 0.05 * Double(row)) : Motion.fan, value: isOpen)
    }

    private func remaining(_ meter: UsageMeter) -> some View {
        Text(meter.remainingLabel)
            .themedFigure(size: 10.5)
            .foregroundStyle(palette.meterText(meter.remainingPercent))
            .contentTransition(.numericText())
            .gridColumnAlignment(.trailing)
    }

    private func timeLeft(_ meter: UsageMeter, prefix: String = "") -> some View {
        Text(meter.timeLeftLabel(at: now).map { prefix + $0 } ?? "")
            .themedText(size: 10.5)
            .foregroundStyle(palette.mutedText)
            .contentTransition(.numericText())
    }
}

private struct ReminderButton: View {
    let plan: Subscription
    let limits: ShownLimits

    @Environment(ResetReminders.self) private var reminders
    @Environment(\.palette) private var palette

    var body: some View {
        let isWaiting = reminders.isWaiting(for: limits, of: plan)
        Button {
            Task { await reminders.toggle(limits, of: plan) }
        } label: {
            Image(systemName: isWaiting ? "bell.fill" : reminders.isAllowed == false ? "bell.slash" : "bell")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(isWaiting ? palette.highlight : palette.text)
                .frame(width: 18, height: 14)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(reminders.hint(for: limits, of: plan))
    }
}
