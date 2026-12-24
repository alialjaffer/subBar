import SubbarCore
import SwiftUI

struct UsageSection: View {
    private static let headerHeight: CGFloat = 26
    private static let rowHeight: CGFloat = 46
    private static let maximumVisibleRows = 3

    let subscriptions: [Subscription]
    let onEdit: (Subscription) -> Void

    @Environment(UsageMonitor.self) private var usage
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("AI limits").font(.system(size: 16, weight: .semibold))
                Spacer()
                Text("Remaining").font(.system(size: 11.5, weight: .medium)).foregroundStyle(palette.secondaryText)
            }
            .frame(height: Self.headerHeight)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(subscriptions, content: row)
                }
            }
            .scrollIndicators(.automatic)
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: CGFloat(Self.visibleRows(for: subscriptions.count)) * Self.rowHeight)
        }
        .padding(.horizontal, Layout.margin)
    }

    static func height(for count: Int) -> CGFloat {
        count == 0 ? 0 : headerHeight + CGFloat(visibleRows(for: count)) * rowHeight
    }

    private static func visibleRows(for count: Int) -> Int {
        min(count, maximumVisibleRows)
    }

    private func row(for subscription: Subscription) -> some View {
        HStack(spacing: 14) {
            SubscriptionIcon(subscription, size: 30).help(subscription.name)
            reading(for: subscription)
        }
        .frame(height: Self.rowHeight)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(subscription.name)
        .contentShape(.rect)
        .onTapGesture { onEdit(subscription) }
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onEdit(subscription) }
    }

    @ViewBuilder
    private func reading(for subscription: Subscription) -> some View {
        switch subscription.usageAccount.flatMap({ usage.readings[$0] }) {
        case .report(let report):
            if let balance = report.balance {
                BalanceView(balance: balance)
            }
            ForEach(report.meters, id: \.self) { MeterView(meter: $0) }
        case .problem(let message):
            Text(message)
                .font(.system(size: 11))
                .foregroundStyle(palette.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        case nil:
            ProgressView().controlSize(.small).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct BalanceView: View {
    let balance: UsageReport.Balance

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Balance").font(.system(size: 10.5)).foregroundStyle(palette.secondaryText)
            Text(currency.format.string(balance.amount, in: balance.currency))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(balance.amount <= 0 ? palette.critical : palette.text)
                .monospacedDigit()
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MeterView: View {
    let meter: UsageMeter

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 0) {
                Text(meter.window.label).foregroundStyle(palette.secondaryText)
                Spacer(minLength: 2)
                Text(meter.remainingPercent / 100, format: .percent.precision(.fractionLength(0)))
                    .fontWeight(.semibold)
                    .foregroundStyle(meter.remainingPercent <= 10 ? palette.critical : palette.text)
                    .monospacedDigit()
            }
            .font(.system(size: 10.5))
            GeometryReader { proxy in
                Capsule().fill(palette.control)
                Capsule().fill(tint).frame(width: proxy.size.width * meter.remainingPercent / 100)
            }
            .frame(height: 5)
            Text(resetCaption).font(.system(size: 9)).foregroundStyle(palette.mutedText)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .help(meter.resetsAt.map { "Resets \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "")
    }

    private var resetCaption: String {
        guard let resetsAt = meter.resetsAt else { return " " }
        let timeLeft = Duration.seconds(max(60, resetsAt.timeIntervalSinceNow)).formatted(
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
