import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct AllSubscriptionsView: View {
    let subscriptions: [Subscription]
    let today: CalendarDay
    let onEdit: (Subscription) -> Void
    let onAdd: () -> Void
    let onClose: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette
    @State private var layout: Layout?

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: "All plans") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                IconButton(label: "Add subscription", systemImage: "plus", action: onAdd)
            }
            ScrollView {
                if let layout {
                    VStack(alignment: .leading, spacing: 18) {
                        YearSummary(forecast: layout.forecast)
                            .padding(.horizontal, Metrics.margin)
                        LazyVStack(spacing: 0) {
                            ForEach(layout.plans) { plan in
                                let detail = PlanOrdering.detail(for: plan.subscription, today: today)
                                SubscriptionRow(
                                    subscription: plan.subscription, detail: detail, yearAhead: plan.yearAhead)
                                    .help("Edit \(plan.subscription.name)")
                                    .onTapGesture { onEdit(plan.subscription) }
                                    .accessibilityElement(children: .combine)
                                    .accessibilityAddTraits(.isButton)
                                    .accessibilityAction { onEdit(plan.subscription) }
                            }
                        }
                        .padding(.horizontal, Metrics.margin - 8)
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 14)
                }
            }
            .scrollIndicators(.never)
        }
        .onChange(
            of: Inputs(subscriptions: subscriptions, today: today, main: currency.main, rates: currency.rates),
            initial: true
        ) {
            layout = Layout(
                plans: PlanOrdering.plans(subscriptions, today: today, converter: currency.converter),
                forecast: YearForecast(subscriptions, from: today, using: currency.converter))
        }
        .onExitCommand(perform: onClose)
    }

    private struct Inputs: Equatable {
        let subscriptions: [Subscription]
        let today: CalendarDay
        let main: String
        let rates: ExchangeRates?
    }

    private struct Layout {
        let plans: [PlanEntry]
        let forecast: YearForecast
    }
}

private struct YearSummary: View {
    let forecast: YearForecast

    @State private var hovered: CalendarMonth?
    @State private var chartWidth: CGFloat = 0
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("The next 12 months").themedText(size: 12).foregroundStyle(palette.secondaryText)
                Text(money(forecast.total))
                    .themedTitle(size: 34)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("\(money(forecast.total / 12)) a month on average")
                    .themedText(size: 12)
                    .foregroundStyle(palette.secondaryText)
            }
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(forecast.months, content: bar)
            }
            .frame(height: 104, alignment: .bottom)
            .contentShape(.rect)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { chartWidth = $0 }
            .onContinuousHover { phase in
                switch phase {
                case .active(let point): hovered = month(at: point.x)
                case .ended: hovered = nil
                }
            }
        }
    }

    private func bar(_ month: YearForecast.Month) -> some View {
        let isMarked = month.month == (hovered ?? forecast.highest?.month)
        let peak = max(forecast.highest?.amount ?? 1, 1)
        let height = 62 * NSDecimalNumber(decimal: month.amount / peak).doubleValue
        return VStack(spacing: 4) {
            Text(isMarked ? money(month.amount) : " ")
                .themedFigure(size: 10.5)
                .fixedSize()
                .frame(width: 0)
            palette.shape(4)
                .fill(isMarked ? palette.highlight : palette.border)
                .frame(height: max(2, height))
            Text(month.month.shortName.prefix(1))
                .themedText(size: 10)
                .foregroundStyle(isMarked ? palette.text : palette.mutedText)
        }
        .frame(maxWidth: .infinity)
        .animation(Motion.quick, value: isMarked)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(month.month.name), \(money(month.amount))")
    }

    private func month(at x: CGFloat) -> CalendarMonth? {
        guard chartWidth > 0, !forecast.months.isEmpty else { return nil }
        let index = Int(x / chartWidth * CGFloat(forecast.months.count))
        return forecast.months[min(max(index, 0), forecast.months.count - 1)].month
    }

    private func money(_ amount: Decimal) -> String {
        currency.format.string(amount, in: currency.main)
    }
}
