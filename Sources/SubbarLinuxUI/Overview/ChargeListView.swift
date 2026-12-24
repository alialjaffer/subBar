import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func chargeListView(context: AppContext, actions: OverviewActions, charges: [Charge]) -> Widget {
    let model = actions.model
    let title = model.selectedDay?.longLabel ?? (model.month < model.today.calendarMonth ? "Past" : "Upcoming")
    let trailing: Widget = model.selectedDay == nil
        ? sortDropdown(model)
        : Button("Show all") { actions.model.clearSelection() }.buttonRole(.pill)
    let header = Box(.horizontal, children: [Label(title).css("title-16").xalign(0).hexpand(), trailing])
        .sizeRequest(height: 26)
        .margin(top: 0, leading: 22, bottom: 0, trailing: 22)
    return Box(.vertical, spacing: 4, children: [header, chargeRows(context: context, actions: actions, charges: charges)])
        .vexpand()
}

@MainActor
private func chargeRows(context: AppContext, actions: OverviewActions, charges: [Charge]) -> Widget {
    guard !charges.isEmpty else {
        return Label(emptyMessage(actions.model))
            .css("text-12", "secondary")
            .align(horizontal: .center, vertical: .center)
            .vexpand()
    }
    let rows = charges.map { chargeRow($0, context: context, actions: actions) }
    return ScrollArea(Box(.vertical, spacing: 0, children: rows), maxHeight: nil)
        .margin(top: 0, leading: 14, bottom: 10, trailing: 14)
        .vexpand()
}

@MainActor
func chargeListHeight(for count: Int) -> Int {
    40 + min(count, 4) * 42
}

@MainActor
private func emptyMessage(_ model: OverviewModel) -> String {
    model.month == model.today.calendarMonth
        ? "Nothing left to pay this month" : "No charges in \(model.month.name)"
}

@MainActor
private func sortDropdown(_ model: OverviewModel) -> Widget {
    let orders = ChargeOrder.allCases
    let index = orders.firstIndex(of: model.order) ?? 0
    return Dropdown(orders.map(\.label), selected: index) { choice in
        guard orders.indices.contains(choice) else { return }
        model.order = orders[choice]
    }
    .css("dropdown-button")
    .accessibleLabel("Sort, \(model.order.label)")
    .tooltip("Sort charges")
}
