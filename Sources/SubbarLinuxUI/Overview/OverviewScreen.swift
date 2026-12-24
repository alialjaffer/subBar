import GtkKit
import SubbarCore
import SubbarState

@MainActor
package final class OverviewScreen: Box {
    private let model: OverviewModel
    private var swipe = SwipeTracker()
    private var lastScroll: ContinuousClock.Instant?

    package init(
        context: AppContext,
        model: OverviewModel,
        navigate: @escaping @MainActor (PanelModel.Screen) -> Void,
        toggleSide: @escaping @MainActor (PanelModel.SidePanel) -> Void
    ) {
        self.model = model
        let actions = OverviewActions(context: context, model: model, navigate: navigate, toggleSide: toggleSide)
        let content = Box(.vertical, children: [
            overviewHeader(actions: actions),
            monthBalanceView(context: context, model: model),
            Live { [context, actions] in calendarCard(context: context, actions: actions) }
                .margin(top: 22, leading: 22, bottom: 0, trailing: 22),
            overviewUsageSlot(context: context, actions: actions),
            overviewListSlot(context: context, actions: actions),
        ])
        let root = Overlay(child: content.vexpand(), overlays: [moveDialogSlot(actions: actions)])
        super.init(.vertical, children: [root])
        content.onScroll { [weak self] dx, _ in self?.scrolled(dx) }
    }

    private func scrolled(_ dx: Double) {
        let now = ContinuousClock.now
        if lastScroll.map({ now - $0 >= .milliseconds(400) }) ?? true {
            swipe.begin()
        }
        lastScroll = now
        guard let direction = swipe.move(x: dx, y: 0), model.pendingMove == nil else { return }
        model.show(model.month.adding(months: direction == .left ? 1 : -1))
    }
}
