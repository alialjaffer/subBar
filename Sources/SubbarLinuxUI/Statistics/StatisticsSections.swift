import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func statisticsSections(
    _ statistics: SpendingStatistics,
    measure: StatisticsMeasure,
    context: AppContext,
    palette: LinuxPalette,
    onEdit: @escaping @MainActor (Subscription) -> Void
) -> Widget {
    let plans = StatisticsPresentation.ranked(statistics.plans, by: { $0.amounts }, measure)
        .prefix(StatisticsPresentation.planLimit)
    let planLargest = plans.first?.amounts
    let planRows: [Widget] = plans.enumerated().map { index, plan in
        planButton(
            plan, isFirst: index == 0,
            fraction: StatisticsPresentation.fraction(plan.amounts, of: planLargest, measure),
            measure: measure, context: context, palette: palette, onEdit: onEdit)
    }
    let categories = StatisticsPresentation.ranked(statistics.categories, by: { $0.amounts }, measure)
    let categoryLargest = categories.first?.amounts
    let categoryRows: [Widget] = categories.enumerated().map { index, item in
        categoryRow(
            item, isFirst: index == 0,
            fraction: StatisticsPresentation.fraction(item.amounts, of: categoryLargest, measure),
            total: statistics.total, measure: measure, context: context, palette: palette)
    }
    return Box(.vertical, spacing: 24, children: [
        section("Most expensive", rows: planRows),
        section("Categories", rows: categoryRows),
    ])
}

@MainActor
private func section(_ title: String, rows: [Widget]) -> Widget {
    let heading = Label(title).css("title-16").xalign(0)
    return Box(.vertical, spacing: 12, children: [heading] + rows)
}

@MainActor
private func planButton(
    _ plan: SpendingStatistics.Plan, isFirst: Bool, fraction: Double, measure: StatisticsMeasure,
    context: AppContext, palette: LinuxPalette, onEdit: @escaping @MainActor (Subscription) -> Void
) -> Widget {
    let name = plan.subscription.name
    let value = MoneyText.string(StatisticsPresentation.amount(plan.amounts, measure), in: context.currency)
    let icon = subscriptionIcon(plan.subscription, size: 28, context: context)
    let row = rankedRow(
        title: name, value: value, detail: nil, fraction: fraction, isFirst: isFirst, icon: icon, palette: palette)
    return activatableRow(
        row, label: StatisticsPresentation.accessibilityLabel(title: name, value: value, detail: nil)
    ) {
        onEdit(plan.subscription)
    }
    .tooltip("Edit \(name)")
}

@MainActor
private func categoryRow(
    _ item: SpendingStatistics.Category, isFirst: Bool, fraction: Double, total: SpendingStatistics.Amounts,
    measure: StatisticsMeasure, context: AppContext, palette: LinuxPalette
) -> Widget {
    let title = item.category.label
    let value = MoneyText.string(StatisticsPresentation.amount(item.amounts, measure), in: context.currency)
    let detail = StatisticsPresentation.share(item.amounts, of: total, measure)
    let row = rankedRow(
        title: title, value: value, detail: detail, fraction: fraction, isFirst: isFirst,
        icon: categoryTile(item.category, palette: palette), palette: palette)
    return row.accessibleLabel(
        StatisticsPresentation.accessibilityLabel(title: title, value: value, detail: detail))
}
