import SubbarCore
import SwiftUI

package struct BalanceView: View {
    private let balance: UsageReport.Balance
    private let format: MoneyFormat

    @Environment(\.palette) private var palette

    package init(balance: UsageReport.Balance, format: MoneyFormat) {
        self.balance = balance
        self.format = format
    }

    package var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Balance").themedLabel(size: 10.5).foregroundStyle(palette.secondaryText)
            Text(format.string(balance.amount, in: balance.currency))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(balance.amount <= 0 ? palette.critical : palette.text)
                .monospacedDigit()
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

package struct MeterView: View {
    private let meter: UsageMeter
    private let now: Date

    @Environment(\.palette) private var palette

    package init(meter: UsageMeter, now: Date = .now) {
        self.meter = meter
        self.now = now
    }

    package var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 0) {
                Text(meter.window.label).themedLabel(size: 10.5).foregroundStyle(palette.secondaryText)
                Spacer(minLength: 2)
                Text(meter.remainingPercent / 100, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(meter.remainingPercent <= 10 ? palette.critical : palette.text)
                    .monospacedDigit()
            }
            MeterBar(fraction: meter.remainingPercent / 100, tint: tint)
            Text(resetCaption).themedLabel(size: 9).foregroundStyle(palette.mutedText)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .help(meter.resetsAt.map { "Resets \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "")
    }

    private var resetCaption: String {
        guard let resetsAt = meter.resetsAt else { return " " }
        let timeLeft = Duration.seconds(max(60, resetsAt.timeIntervalSince(now))).formatted(
            .units(allowed: [.days, .hours, .minutes], width: .narrow, maximumUnitCount: 1))
        return "Resets in \(timeLeft)"
    }

    private var tint: Color {
        switch meter.remainingPercent {
        case ...10: palette.critical
        case ...30: palette.warning
        default: palette.good
        }
    }
}
