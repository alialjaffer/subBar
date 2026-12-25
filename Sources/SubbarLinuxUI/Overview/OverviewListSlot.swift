import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func overviewListSlot(context: AppContext, actions: OverviewActions) -> Widget {
    Live { [context, actions] in
        let model = actions.model
        let subscriptions = context.store.subscriptions
        guard !subscriptions.isEmpty else { return emptyLibraryView(actions) }
        var children: [Widget] = []
        let upcoming = OverviewPreferences.showsUpcoming
        if upcoming {
            let charges = subscriptions.charges(in: model.month)
            let listed = model.listedCharges(from: charges, using: context.currency.converter)
            let list = chargeListView(context: context, actions: actions, charges: listed)
            let topMargin = context.store.trackedSubscriptions.isEmpty ? 26 : 12
            children.append(
                list.vexpand()
                    .margin(top: topMargin, leading: 0, bottom: 0, trailing: 0))
        }
        if context.store.hasExamples {
            children.append(
                Button("Remove examples") { context.store.removeExamples() }
                    .buttonRole(.pill)
                    .margin(top: 14, leading: 0, bottom: 14, trailing: 0)
                    .align(horizontal: .center))
        }
        return Box(.vertical, spacing: 0, children: children)
            .margin(top: 0, leading: 0, bottom: upcoming || context.store.hasExamples ? 0 : 24, trailing: 0)
    }
    .vexpand()
}

@MainActor
private func emptyLibraryView(_ actions: OverviewActions) -> Widget {
    let add = Button("Add subscription") { actions.navigate(.adding(actions.model.today)) }
        .buttonRole(.primary)
    let examples = Button("Load examples") {
        actions.store.addExamples(in: actions.model.today.calendarMonth)
    }
    .buttonRole(.secondary)
    return Box(.vertical, spacing: 12, children: [
        Label("No subscriptions yet").css("text-14-semibold"),
        Box(.horizontal, spacing: 8, children: [add, examples]).align(horizontal: .center),
    ])
    .align(horizontal: .center, vertical: .center)
    .sizeRequest(height: 130)
    .vexpand()
}
