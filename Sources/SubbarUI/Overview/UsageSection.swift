import SubbarCore
import SwiftUI

struct UsageSection: View {
    static let headerHeight: CGFloat = 26
    static let rowHeight: CGFloat = 46

    let subscriptions: [Subscription]
    let onEdit: (Subscription) -> Void

    @Environment(UsageMonitor.self) private var usage

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("AI limits").font(.system(size: 16, weight: .semibold))
                Spacer()
                Text("Remaining").font(.system(size: 11.5, weight: .medium)).foregroundStyle(.secondary)
            }
            .frame(height: Self.headerHeight)
            ForEach(subscriptions) { subscription in
                HStack(spacing: 12) {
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
        }
        .padding(.horizontal, Theme.margin)
    }

    @ViewBuilder
    private func reading(for subscription: Subscription) -> some View {
        switch subscription.usageAccount.flatMap({ usage.readings[$0] }) {
        case .meters(let meters):
            ForEach(UsageMeter.Window.allCases, id: \.self) { window in
                if let meter = meters.first(where: { $0.window == window }) {
                    MeterView(meter: meter)
                }
            }
        case .problem(let message):
            Text(message)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        case nil:
            ProgressView().controlSize(.small).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct MeterView: View {
    let meter: UsageMeter

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 0) {
                Text(meter.window.label).foregroundStyle(.secondary)
                Spacer(minLength: 2)
                Text(meter.remainingPercent / 100, format: .percent.precision(.fractionLength(0)))
                    .fontWeight(.semibold)
                    .foregroundStyle(meter.remainingPercent <= 10 ? .red : .primary)
                    .monospacedDigit()
            }
            .font(.system(size: 10.5))
            GeometryReader { proxy in
                Capsule().fill(Theme.control)
                Capsule().fill(tint).frame(width: proxy.size.width * meter.remainingPercent / 100)
            }
            .frame(height: 5)
            Text("Resets in \(timeLeft)").font(.system(size: 9)).foregroundStyle(.tertiary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .help("Resets \(meter.resetsAt.formatted(date: .abbreviated, time: .shortened))")
    }

    private var timeLeft: String {
        Duration.seconds(max(60, meter.resetsAt.timeIntervalSinceNow)).formatted(
            .units(allowed: [.days, .hours, .minutes], width: .narrow, maximumUnitCount: 1))
    }

    private var tint: Color {
        switch meter.remainingPercent {
        case ...10: .red
        case ...30: .orange
        default: .green
        }
    }
}
