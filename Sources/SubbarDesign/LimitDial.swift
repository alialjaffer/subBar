import SubbarCore
import SwiftUI

package struct LimitDial<Icon: View>: View {
    private let plan: Subscription
    private let report: UsageReport?
    private let now: Date
    private let turns: Double
    private let size: CGFloat
    private let icon: (CGFloat) -> Icon

    @Environment(\.palette) private var palette

    package init(
        plan: Subscription, report: UsageReport?, now: Date, turns: Double = 0, size: CGFloat = 53,
        @ViewBuilder icon: @escaping (CGFloat) -> Icon
    ) {
        self.plan = plan
        self.report = report
        self.now = now
        self.turns = turns
        self.size = size
        self.icon = icon
    }

    package var body: some View {
        let wait = report?.blockingMeter(at: now)?.timeLeftLabel(at: now)
        let iconSize = 36 * scale
        icon(iconSize)
            .overlay { if let wait { cover(wait) } }
            .modifier(BadgeOverlay(text: plan.badge, iconSize: iconSize))
            .frame(width: size, height: size)
            .background { ring(isBlocked: wait != nil).rotationEffect(.degrees(360 * turns)) }
    }

    private var scale: CGFloat { size / 53 }
    private var tickCount: Int { 30 }

    private func cover(_ wait: String) -> some View {
        Circle()
            .fill(palette.background.opacity(0.8))
            .overlay {
                Text(wait)
                    .themedFigure(size: 13 * scale)
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 3)
            }
    }

    @ViewBuilder
    private func ring(isBlocked: Bool) -> some View {
        if let timeLeft = report?.timeLeft(on: plan.clock, at: now) {
            let lit = Int((timeLeft * Double(tickCount)).rounded(.up))
            let tint = isBlocked ? palette.critical : palette.accent
            ForEach(0..<tickCount, id: \.self) { tick in
                Capsule()
                    .fill(tickCount - tick <= lit ? tint : palette.softTrack)
                    .frame(width: 1.8 * scale, height: 5 * scale)
                    .offset(y: 2.5 * scale - size / 2)
                    .rotationEffect(.degrees(Double(tick) * 360 / Double(tickCount)))
            }
        } else {
            let isLow = report.map(plan.hasLowBalance) ?? false
            Circle()
                .strokeBorder(isLow ? palette.warning : palette.softTrack, lineWidth: 1.8 * scale)
                .padding(4 * scale)
        }
    }
}

package struct LimitCaption: View {
    private let plan: Subscription
    private let report: UsageReport
    private let now: Date
    private let format: MoneyFormat

    @Environment(\.palette) private var palette

    package init(plan: Subscription, report: UsageReport, now: Date, format: MoneyFormat) {
        self.plan = plan
        self.report = report
        self.now = now
        self.format = format
    }

    package var body: some View {
        if let balance = report.balance {
            Text(format.string(balance.amount, in: balance.currency))
                .themedFigure(size: 11)
                .foregroundStyle(tint(for: balance))
        } else if let credits = report.creditsInUse(at: now) {
            Text("\(credits.label) cr").themedFigure(size: 11).foregroundStyle(palette.text)
        } else if let meter = report.lowestMeter(at: now) {
            HStack(spacing: 3) {
                Text(meter.window.shortLabel).themedText(size: 10.5).foregroundStyle(palette.mutedText)
                Text(meter.remainingLabel)
                    .themedFigure(size: 11)
                    .foregroundStyle(palette.meterText(meter.remainingPercent))
            }
        }
    }

    private func tint(for balance: UsageReport.Balance) -> Color {
        if balance.amount <= 0 { return palette.criticalText }
        return plan.hasLowBalance(report) ? palette.warningText : palette.text
    }
}
