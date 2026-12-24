import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct LimitDetails: View {
    let reading: UsageMonitor.Reading?
    let now: Date
    let isOpen: Bool

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.palette) private var palette

    var body: some View {
        Group {
            switch reading {
            case .report(let report): details(of: report)
            case .problem(let message):
                Text(message).themedText(size: 11.5).foregroundStyle(palette.secondaryText).lineLimit(3)
            case nil: ProgressView().controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func details(of report: UsageReport) -> some View {
        VStack(spacing: 5) {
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
                    GridRow { cells(for: meter, row: row) }
                }
                if let credits = report.credits {
                    GridRow {
                        Text("Credits").themedText(size: 10.5).foregroundStyle(palette.secondaryText)
                        Text(credits.label)
                            .themedFigure(size: 10.5)
                            .foregroundStyle(palette.text)
                            .contentTransition(.numericText())
                    }
                }
            }
        }
        .lineLimit(1)
    }

    @ViewBuilder
    private func cells(for meter: UsageMeter, row: Int) -> some View {
        Text(meter.window.label).themedText(size: 10.5).foregroundStyle(palette.secondaryText)
        MeterBar(
            fraction: isOpen || reduceMotion ? meter.remainingPercent / 100 : 0,
            tint: palette.meterTint(meter.remainingPercent), track: palette.softTrack)
            .animation(isOpen ? Motion.fan.delay(0.08 + 0.05 * Double(row)) : Motion.fan, value: isOpen)
        Text(meter.remainingLabel)
            .themedFigure(size: 10.5)
            .foregroundStyle(palette.meterText(meter.remainingPercent))
            .contentTransition(.numericText())
            .gridColumnAlignment(.trailing)
        Text(meter.timeLeftLabel(at: now).map { "in \($0)" } ?? "")
            .themedText(size: 10.5)
            .foregroundStyle(palette.mutedText)
            .contentTransition(.numericText())
            .gridColumnAlignment(.trailing)
    }
}
