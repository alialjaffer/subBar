import SubbarCore
import SwiftUI

package struct BalanceView: View {
    private let label: String
    private let amount: String
    private let isEmpty: Bool

    @Environment(\.palette) private var palette

    package init(balance: UsageReport.Balance, format: MoneyFormat) {
        label = "Balance"
        amount = format.string(balance.amount, in: balance.currency)
        isEmpty = balance.amount <= 0
    }

    package init(credits: UsageReport.Credits) {
        label = "Credits"
        amount = credits.label
        isEmpty = false
    }

    package var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).themedText(size: 10.5).foregroundStyle(palette.secondaryText)
            Text(amount)
                .themedFigure(size: 14)
                .foregroundStyle(isEmpty ? palette.critical : palette.text)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

package struct MeterView: View {
    private let title: String
    private let meter: UsageMeter
    private let now: Date

    @Environment(\.palette) private var palette

    package init(title: String, meter: UsageMeter, now: Date = .now) {
        self.title = title
        self.meter = meter
        self.now = now
    }

    package var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 0) {
                Text(title).minimumScaleFactor(0.7).themedText(size: 10.5).foregroundStyle(palette.secondaryText)
                Spacer(minLength: 2)
                Text(meter.remainingLabel)
                    .themedFigure(size: 10.5)
                    .foregroundStyle(meter.remainingPercent <= 10 ? palette.critical : palette.text)
            }
            MeterBar(fraction: meter.remainingPercent / 100, tint: palette.meterTint(meter.remainingPercent))
            Text(ResetCaption.text(resetsAt: meter.resetsAt, now: now))
                .themedText(size: 9)
                .foregroundStyle(palette.mutedText)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .help(meter.resetsAt.map { "Resets \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "")
    }
}
