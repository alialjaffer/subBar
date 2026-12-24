import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct StatisticsView: View {
    private enum Measure: Hashable { case soFar, perYear }

    private static let planLimit = 5

    let subscriptions: [Subscription]
    let today: CalendarDay
    let onEdit: (Subscription) -> Void
    let onClose: () -> Void

    @State private var statistics: SpendingStatistics?
    @State private var measure = Measure.soFar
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
                Text(money(amount(statistics.total)))
                    .themedTitle(size: 36)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text(caption(statistics)).themedText(size: 12.5).foregroundStyle(palette.secondaryText)
            }
            SegmentedChoice(options: [(.soFar, "Paid so far"), (.perYear, "Next 12 months")], selection: $measure)
            section("Most expensive") {
                let plans = ranked(statistics.plans, by: \.amounts).prefix(Self.planLimit)
                ForEach(Array(plans.enumerated()), id: \.element.id) { index, plan in
                    Button { onEdit(plan.subscription) } label: {
                        RankedBar(
                            title: plan.subscription.name, value: money(amount(plan.amounts)), detail: nil,
                            fraction: fraction(plan.amounts, of: plans.first?.amounts), isFirst: index == 0
                        ) {
                            SubscriptionIcon(plan.subscription, size: 28)
                        }
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))
                    .help("Edit \(plan.subscription.name)")
                }
            }
            section("Categories") {
                let categories = ranked(statistics.categories, by: \.amounts)
                ForEach(Array(categories.enumerated()), id: \.element.id) { index, item in
                    RankedBar(
                        title: item.category.label, value: money(amount(item.amounts)),
                        detail: share(item.amounts, of: statistics.total),
                        fraction: fraction(item.amounts, of: categories.first?.amounts), isFirst: index == 0
                    ) {
                        Image(systemName: item.category.symbol)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(palette.secondaryText)
                            .frame(width: 28, height: 28)
                            .background(palette.control, in: palette.shape(8))
                    }
                }
            }
            Text(footnote(statistics))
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

    private func amount(_ amounts: SpendingStatistics.Amounts) -> Decimal {
        measure == .soFar ? amounts.soFar : amounts.perYear
    }

    private func ranked<Item>(_ items: [Item], by amounts: KeyPath<Item, SpendingStatistics.Amounts>) -> [Item] {
        items.filter { amount($0[keyPath: amounts]) > 0 }
            .sorted { amount($0[keyPath: amounts]) > amount($1[keyPath: amounts]) }
    }

    private func fraction(_ amounts: SpendingStatistics.Amounts, of largest: SpendingStatistics.Amounts?) -> Double {
        guard let largest, amount(largest) > 0 else { return 0 }
        return NSDecimalNumber(decimal: amount(amounts) / amount(largest)).doubleValue
    }

    private func share(_ amounts: SpendingStatistics.Amounts, of total: SpendingStatistics.Amounts) -> String? {
        guard amount(total) > 0 else { return nil }
        return NSDecimalNumber(decimal: amount(amounts) / amount(total)).doubleValue
            .formatted(.percent.precision(.fractionLength(0)))
    }

    private func caption(_ statistics: SpendingStatistics) -> String {
        guard measure == .soFar else { return "due in the next 12 months" }
        guard let first = statistics.firstPayment else { return "Nothing paid yet" }
        return "paid since \(first.mediumLabel)"
    }

    private func footnote(_ statistics: SpendingStatistics) -> String {
        let note = "Worked out from today's prices."
        guard statistics.unconvertedCount > 0 else { return note }
        return "\(note) \(statistics.unconvertedCount) left out because the exchange rate is missing."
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
        .accessibilityLabel([title, value, detail].compactMap { $0 }.joined(separator: ", "))
    }
}
