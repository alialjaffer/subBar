import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct StatisticsView: View {
    let subscriptions: [Subscription]
    let today: CalendarDay
    let onEdit: (Subscription) -> Void
    let onClose: () -> Void

    @State private var statistics: SpendingStatistics?
    @State private var measure = StatisticsMeasure.soFar
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: "Statistics") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                EmptyView()
            }
            ScrollView {
                if let statistics {
                    content(statistics)
                        .padding(.horizontal, Metrics.margin)
                        .padding(.top, 20)
                        .padding(.bottom, 18)
                }
            }
            .scrollIndicators(.never)
        }
        .onChange(of: Inputs(subscriptions: subscriptions, main: currency.main, rates: currency.rates), initial: true) {
            statistics = SpendingStatistics(subscriptions, today: today, using: currency.converter)
        }
        .onExitCommand(perform: onClose)
    }

    private struct Inputs: Equatable {
        let subscriptions: [Subscription]
        let main: String
        let rates: ExchangeRates?
    }

    private func content(_ statistics: SpendingStatistics) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 2) {
                Text(money(StatisticsPresentation.amount(statistics.total, measure)))
                    .themedTitle(size: 36)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text(StatisticsPresentation.caption(statistics, measure)).themedText(size: 12.5).foregroundStyle(palette.secondaryText)
            }
            SegmentedChoice(options: [(.soFar, "Paid so far"), (.perYear, "Next 12 months")], selection: $measure)
            section("Most expensive") {
                let plans = StatisticsPresentation.ranked(statistics.plans, by: \.amounts, measure)
                    .prefix(StatisticsPresentation.planLimit)
                ForEach(Array(plans.enumerated()), id: \.element.id) { index, plan in
                    Button { onEdit(plan.subscription) } label: {
                        RankedBar(
                            title: plan.subscription.name,
                            value: money(StatisticsPresentation.amount(plan.amounts, measure)), detail: nil,
                            fraction: StatisticsPresentation.fraction(plan.amounts, of: plans.first?.amounts, measure),
                            isFirst: index == 0
                        ) {
                            SubscriptionIcon(plan.subscription, size: 28)
                        }
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))
                    .help("Edit \(plan.subscription.name)")
                }
            }
            section("Categories") {
                let categories = StatisticsPresentation.ranked(statistics.categories, by: \.amounts, measure)
                ForEach(Array(categories.enumerated()), id: \.element.id) { index, item in
                    RankedBar(
                        title: item.category.label,
                        value: money(StatisticsPresentation.amount(item.amounts, measure)),
                        detail: StatisticsPresentation.share(item.amounts, of: statistics.total, measure),
                        fraction: StatisticsPresentation.fraction(item.amounts, of: categories.first?.amounts, measure),
                        isFirst: index == 0
                    ) {
                        Image(systemName: item.category.symbol)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(palette.secondaryText)
                            .frame(width: 28, height: 28)
                            .background(palette.control, in: palette.shape(8))
                    }
                }
            }
            Text(StatisticsPresentation.footnote(statistics))
                .themedText(size: 11)
                .foregroundStyle(palette.mutedText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .animation(Motion.quick, value: measure)
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).themedTitle(size: 16)
            content()
        }
    }

    private func money(_ amount: Decimal) -> String {
        currency.format.string(amount, in: currency.main)
    }
}

private struct RankedBar<Icon: View>: View {
    let title: String
    let value: String
    let detail: String?
    let fraction: Double
    let isFirst: Bool
    @ViewBuilder let icon: Icon

    @State private var isShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 10) {
            icon
            VStack(spacing: 5) {
                HStack(spacing: 6) {
                    Text(title).themedText(size: 12.5, weight: .semibold).foregroundStyle(palette.text)
                    if let detail {
                        Text(detail).themedFigure(size: 11, weight: .regular).foregroundStyle(palette.secondaryText)
                    }
                    Spacer(minLength: 4)
                    Text(value).themedFigure(size: 12).foregroundStyle(palette.text)
                }
                .lineLimit(1)
                GeometryReader { proxy in
                    palette.shape(4)
                        .fill(isFirst ? palette.highlight : palette.border)
                        .frame(width: max(3, proxy.size.width * (isShown || reduceMotion ? fraction : 0)))
                }
                .frame(height: 6)
            }
        }
        .animation(.spring(duration: 0.5, bounce: 0.12), value: isShown)
        .onAppear { isShown = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(StatisticsPresentation.accessibilityLabel(title: title, value: value, detail: detail))
    }
}
