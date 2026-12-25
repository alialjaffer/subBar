import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func chargeRow(_ charge: Charge, context: AppContext, actions: OverviewActions) -> Widget {
    let today = actions.model.today
    let isPaid = charge.isPaid(today: today)
    let detail = isPaid ? "Paid" : charge.day.relativeLabel(to: today)
    let row = subscriptionRow(charge.subscription, detail: detail, context: context, isPaid: isPaid) {}
    let name = charge.subscription.name
    let state = isPaid ? "paid" : "not paid"
    return Button(child: row) { actions.togglePaid(charge) }
        .accessibleLabel("\(name), \(charge.day.longLabel), \(state)")
        .tooltip("Click to mark as \(isPaid ? "not paid" : "paid"). Right-click to edit.")
        .onRightClick { actions.edit(charge.subscription) }
        .draggable(text: ChargeDragPayload.text(for: charge)) { chargeDragPreview(charge) }
}
