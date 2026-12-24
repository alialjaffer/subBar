import SubbarCore
import SubbarDesign
import SwiftUI

struct AllSubscriptionsView: View {
    let subscriptions: [Subscription]
    let today: CalendarDay
    let onEdit: (Subscription) -> Void
    let onAdd: () -> Void
    let onClose: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: "All plans") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                IconButton(label: "Add subscription", systemImage: "plus", action: onAdd)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    YearSummary(forecast: YearForecast(subscriptions, from: today, using: currency.converter))
                        .padding(.horizontal, Metrics.margin)
                    LazyVStack(spacing: 0) {
                        ForEach(plans, id: \.subscription.id) { subscription, yearAhead in
                            SubscriptionRow(
                                subscription: subscription, detail: detail(for: subscription), yearAhead: yearAhead)
                                .onTapGesture { onEdit(subscription) }
                                .accessibilityElement(children: .combine)
                                .accessibilityAddTraits(.isButton)
                                .accessibilityAction { onEdit(subscription) }
                        }
                    }
                    .padding(.horizontal, Metrics.margin - 8)
                }
                .padding(.top, 20)
                .padding(.bottom, 14)
            }
            .scrollIndicators(.never)
        }
        .onExitCommand(perform: onClose)
    }

    private var plans: [(subscription: Subscription, yearAhead: Decimal)] {
        subscriptions
            .map { ($0, YearForecast([$0], from: today, using: currency.converter).total) }
            .sorted { ($0.1, $1.0.name) > ($1.1, $0.0.name) }
    }

    private func detail(for subscription: Subscription) -> String {
        guard let next = subscription.nextCharge(from: today) else { return "Ended" }
        return "\(subscription.cycle.label) · \(next.relativeLabel(to: today))"
    }
}

private struct YearSummary: View {
    let forecast: YearForecast

    @State private var hovered: CalendarMonth?
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("The next 12 months").themedLabel(size: 12).foregroundStyle(palette.secondaryText)
                Text(money(forecast.total))
                    .font(.system(size: 34, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("\(money(forecast.total / 12)) a month on average")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.secondaryText)
            }
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(forecast.months, content: bar)
            }
            .frame(height: 104, alignment: .bottom)
        }
    }

    private func bar(_ month: YearForecast.Month) -> some View {
        let isMarked = month.month == (hovered ?? forecast.highest?.month)
        let peak = max(forecast.highest?.amount ?? 1, 1)
        let height = 62 * NSDecimalNumber(decimal: month.amount / peak).doubleValue
        return VStack(spacing: 4) {
            Text(isMarked ? money(month.amount) : " ")
                .font(.system(size: 10.5, weight: .semibold))
                .monospacedDigit()
                .fixedSize()
                .frame(width: 0)
            palette.shape(4)
                .fill(isMarked ? palette.accent : palette.border)
                .frame(height: max(2, height))
            Text(month.month.shortName.prefix(1))
                .themedLabel(size: 10)
                .foregroundStyle(isMarked ? palette.text : palette.mutedText)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .onHover { hovered = $0 ? month.month : nil }
        .animation(Motion.quick, value: isMarked)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(month.month.name), \(money(month.amount))")
    }

    private func money(_ amount: Decimal) -> String {
        currency.format.string(amount, in: currency.main)
    }
}
