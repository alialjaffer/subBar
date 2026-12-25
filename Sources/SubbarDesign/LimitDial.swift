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
        let limits = report.map(plan.limits) ?? []
        let isDouble = limits.count > 1
        let wait = limits.first?.report.blockingMeter(at: now)?.timeLeftLabel(at: now)
        icon((isDouble ? 30 : 36) * scale)
            .overlay { if let wait { cover(wait) } }
            .overlay(alignment: .bottom) { label }
            .frame(width: size, height: size)
            .background {
                ZStack {
                    ring(for: limits.first?.report, shape: isDouble ? .outer : .single)
                    if isDouble { ring(for: limits[1].report, shape: .inner) }
                }
                .rotationEffect(.degrees(360 * turns))
            }
    }

    private var scale: CGFloat { size / 53 }

    @ViewBuilder
    private var label: some View {
        if let badge = plan.badge, !badge.isEmpty {
            Text(badge)
                .themedText(size: 8 * scale, weight: .bold)
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(palette.highlightText)
                .padding(.horizontal, 3.5 * scale)
                .frame(minHeight: 11.5 * scale)
                .background(palette.highlight, in: palette.shape(100))
                .overlay(palette.shape(100).strokeBorder(palette.background, lineWidth: 1))
                .offset(y: 1.5 * scale)
        }
    }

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
    private func ring(for report: UsageReport?, shape: LimitRing.Shape) -> some View {
        if let timeLeft = report?.timeLeft(on: plan.clock, at: now) {
            let ring = LimitRing(timeLeft: timeLeft)
            let isBlocked = report?.blockingMeter(at: now) != nil
            let tint = isBlocked ? palette.critical : palette.accent
            ForEach(0..<LimitRing.notches, id: \.self) { notch in
                let edge = isBlocked ? 0 : ring.edge(at: notch)
                let outward = shape.outwardGrowth * edge
                let inward = shape.inwardGrowth * edge
                Capsule()
                    .fill(ring.isLit(notch) ? tint : palette.softTrack)
                    .overlay { Capsule().fill(palette.highlight).opacity(edge) }
                    .frame(width: shape.width * scale, height: (shape.length + outward + inward) * scale)
                    .offset(y: ((shape.length + inward - outward) / 2 - shape.radius) * scale)
                    .rotationEffect(.degrees(Double(notch) * 360 / Double(LimitRing.notches)))
            }
        } else {
            let isLow = report.map(plan.hasLowBalance) ?? false
            Circle()
                .strokeBorder(isLow ? palette.warning : palette.softTrack, lineWidth: shape.width * scale)
                .frame(width: 2 * (shape.radius - 4) * scale)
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
            Text(format.short(balance.amount, in: balance.currency))
                .themedFigure(size: 11)
                .foregroundStyle(tint(for: balance))
        } else if let credits = main.creditsInUse(at: now) {
            Text("\(credits.label) cr").themedFigure(size: 11).foregroundStyle(palette.text)
        } else if let meter = main.lowestMeter(at: now) {
            HStack(spacing: 3) {
                Text(meter.window.shortLabel).themedText(size: 10.5).foregroundStyle(palette.mutedText)
                Text(meter.remainingLabel)
                    .themedFigure(size: 11)
                    .foregroundStyle(palette.meterText(meter.remainingPercent))
            }
        }
    }

    private var main: UsageReport { plan.limits(in: report)[0].report }

    private func tint(for balance: UsageReport.Balance) -> Color {
        if balance.amount <= 0 { return palette.criticalText }
        return plan.hasLowBalance(report) ? palette.warningText : palette.text
    }
}
