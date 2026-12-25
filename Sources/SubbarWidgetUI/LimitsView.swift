import SubbarCore
import SubbarDesign
import SwiftUI
import WidgetKit

package struct LimitsView: View {
    private let entry: SubbarEntry
    private let family: WidgetFamily

    package init(entry: SubbarEntry, family: WidgetFamily) {
        self.entry = entry
        self.family = family
    }

    package var body: some View {
        WidgetSurface(entry: entry) { snapshot in
            let usage = snapshot.currentUsage(at: entry.date)
            let format = MoneyFormat(main: snapshot.mainCurrency)
            if usage.isEmpty {
                Message()
            } else if usage.count == 1 || (family == .systemSmall && snapshot.style.limits == .list) {
                single(usage[0], format)
            } else if snapshot.style.limits == .list {
                list(usage, format)
            } else {
                DialGrid(plans: usage, entry: entry, format: format, isSmall: family == .systemSmall)
            }
        }
    }

    private func single(_ plan: LimitedPlan, _ format: MoneyFormat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                WidgetIcon(subscription: plan.subscription, entry: entry, size: 24)
                Text(plan.subscription.name).themedText(size: 12, weight: .semibold).lineLimit(1)
            }
            readings(of: plan, format)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func list(_ plans: [LimitedPlan], _ format: MoneyFormat) -> some View {
        VStack(spacing: 8) {
            ForEach(plans.prefix(3), id: \.subscription.id) { item in
                HStack(spacing: 14) {
                    WidgetIcon(subscription: item.subscription, entry: entry, size: 28)
                    readings(of: item, format)
                }
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func readings(of plan: LimitedPlan, _ format: MoneyFormat) -> some View {
        if let balance = plan.report.balance { BalanceView(balance: balance, format: format) }
        ForEach(plan.subscription.listedMeters(in: plan.report, at: entry.date), id: \.self) {
            MeterView(title: $0.title, meter: $0.meter, now: entry.date)
        }
        if let credits = plan.report.credits { BalanceView(credits: credits) }
    }
}

private typealias LimitedPlan = (subscription: Subscription, report: UsageReport)

private struct DialGrid: View {
    let plans: [LimitedPlan]
    let entry: SubbarEntry
    let format: MoneyFormat
    let isSmall: Bool

    @Environment(\.palette) private var palette

    var body: some View {
        if isSmall {
            rows(Array(plans.prefix(4)), perRow: 2, dial: plans.count > 2 ? 44 : 53)
        } else if plans.count > 5 {
            rows(Array(plans.prefix(10)), perRow: 5, dial: 44)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("AI limits").themedTitle(size: 14)
                    Spacer()
                    Text("Remaining").themedText(size: 10.5).foregroundStyle(palette.secondaryText)
                }
                rows(plans, perRow: plans.count, dial: 58)
            }
        }
    }

    private func rows(_ shown: [LimitedPlan], perRow: Int, dial: CGFloat) -> some View {
        VStack(spacing: 5) {
            ForEach(Array(stride(from: 0, to: shown.count, by: perRow)), id: \.self) { start in
                HStack(spacing: 0) {
                    ForEach(shown[start..<min(start + perRow, shown.count)], id: \.subscription.id) { plan in
                        item(plan, dial: dial).frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func item(_ plan: LimitedPlan, dial: CGFloat) -> some View {
        VStack(spacing: 3) {
            LimitDial(plan: plan.subscription, report: plan.report, now: entry.date, size: dial) {
                WidgetIcon(subscription: plan.subscription, entry: entry, size: $0, isRound: true, showsBadge: false)
            }
            LimitCaption(plan: plan.subscription, report: plan.report, now: entry.date, format: format)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(plan.subscription.name)
    }
}

private struct Message: View {
    @Environment(\.palette) private var palette

    var body: some View {
        Text("No current limits")
            .themedText(size: 12)
            .foregroundStyle(palette.secondaryText)
    }
}
