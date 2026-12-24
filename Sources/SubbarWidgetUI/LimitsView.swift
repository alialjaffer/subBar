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
            } else if family == .systemSmall {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        WidgetIcon(subscription: usage[0].subscription, entry: entry, size: 24)
                        Text(usage[0].subscription.name).themedText(size: 12, weight: .semibold).lineLimit(1)
                    }
                    readings(usage[0].report, format)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 8) {
                    ForEach(usage.prefix(3), id: \.subscription.id) { item in
                        HStack(spacing: 14) {
                            WidgetIcon(subscription: item.subscription, entry: entry, size: 28)
                            readings(item.report, format)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    @ViewBuilder
    private func readings(_ report: UsageReport, _ format: MoneyFormat) -> some View {
        if let balance = report.balance { BalanceView(balance: balance, format: format) }
        ForEach(report.meters, id: \.self) { MeterView(meter: $0, now: entry.date) }
        if let credits = report.credits { BalanceView(credits: credits) }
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
