import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct UsageSection: View {
    private static let headerHeight: CGFloat = 26
    private static let rowHeight: CGFloat = 46
    private static let maximumVisibleRows = 3

    let subscriptions: [Subscription]
    let onEdit: (Subscription) -> Void

    @State private var focus = LimitFocus()
    @Environment(UsageMonitor.self) private var usage
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("AI limits").themedTitle(size: 16)
                Spacer()
                Text(openPlanName ?? "Remaining").lineLimit(1).themedText(size: 11, weight: .medium).foregroundStyle(palette.secondaryText)
            }
            .frame(height: Self.headerHeight)
            switch palette.style.limits {
            case .list: list
            case .strip: LimitStrip(subscriptions: subscriptions, focus: focus, onEdit: onEdit)
            }
        }
        .padding(.horizontal, Metrics.margin)
    }

    static func height(for count: Int, layout: ThemeStyle.Limits) -> CGFloat {
        guard count > 0 else { return 0 }
        return switch layout {
        case .list: headerHeight + CGFloat(visibleRows(for: count)) * rowHeight
        case .strip: headerHeight + LimitStrip.height(for: count)
        }
    }

    private var openPlanName: String? {
        guard palette.style.limits == .strip else { return nil }
        return subscriptions.first { $0.id == focus.plan }?.name
    }

    private var list: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(subscriptions, content: row)
            }
        }
        .scrollIndicators(.automatic)
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: CGFloat(Self.visibleRows(for: subscriptions.count)) * Self.rowHeight)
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
                BalanceView(balance: balance, format: currency.format)
            }
            ForEach(subscription.listedMeters(in: report, at: .now), id: \.self) {
                MeterView(title: $0.title, meter: $0.meter)
            }
            if let credits = report.credits { BalanceView(credits: credits) }
        case .problem(let message):
            Text(message)
                .themedText(size: 11)
                .foregroundStyle(palette.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        case nil:
            ProgressView().controlSize(.small).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
