import GtkKit
import SubbarCore
import SubbarState

@MainActor
package final class OverviewScreen: Box {
    package init(
        context: AppContext,
        model: OverviewModel,
        navigate: @escaping @MainActor (PanelModel.Screen) -> Void,
        toggleSide: @escaping @MainActor (PanelModel.SidePanel) -> Void
    ) {
        model.clearSelection()
        let actions = OverviewActions(context: context, model: model, navigate: navigate, toggleSide: toggleSide)
        let calendar = Live { [context, actions] in calendarCard(context: context, actions: actions) }
            .vexpand(false)
        actions.calendar = calendar
        let content = Box(.vertical, children: [
            overviewHeader(actions: actions),
            monthBalanceView(context: context, model: model),
            calendar
                .margin(top: 22, leading: 22, bottom: 0, trailing: 22),
            overviewUsageSlot(context: context, actions: actions),
            overviewListSlot(context: context, actions: actions),
        ])
        let root = Overlay(child: content.vexpand(), overlays: [
            dayCardSlot(context: context, actions: actions), moveDialogSlot(actions: actions),
        ])
        actions.root = root
        super.init(.vertical, children: [root])
    }
}
