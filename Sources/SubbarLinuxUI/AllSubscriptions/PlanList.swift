import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func planList(
    subscriptions: [Subscription],
    today: CalendarDay,
    context: AppContext,
    onEdit: @escaping @MainActor (Subscription) -> Void
) -> Widget {
    Live {
        let plans = PlanOrdering.plans(subscriptions, today: today, converter: context.currency.converter)
        let rows = plans.map { plan in planRow(plan, today: today, context: context, onEdit: onEdit) }
        return Box(.vertical, spacing: 0, children: rows)
    }
}

@MainActor
private func planRow(
    _ plan: PlanEntry,
    today: CalendarDay,
    context: AppContext,
    onEdit: @escaping @MainActor (Subscription) -> Void
) -> Widget {
    let subscription = plan.subscription
    let detail = PlanOrdering.detail(for: subscription, today: today)
    let row = subscriptionRow(subscription, detail: detail, context: context, yearAhead: plan.yearAhead, onOpen: {})
    return activatableRow(row, label: "Edit \(subscription.name), \(detail)") {
        onEdit(subscription)
    }
    .tooltip("Edit \(subscription.name)")
}
