import Foundation
import GtkKit
import SubbarCore
import SubbarState

@MainActor
final class OverviewActions {
    let context: AppContext
    let model: OverviewModel
    let pulse = PaidPulse()
    let navigate: @MainActor (PanelModel.Screen) -> Void
    let toggleSide: @MainActor (PanelModel.SidePanel) -> Void

    init(
        context: AppContext,
        model: OverviewModel,
        navigate: @escaping @MainActor (PanelModel.Screen) -> Void,
        toggleSide: @escaping @MainActor (PanelModel.SidePanel) -> Void
    ) {
        self.context = context
        self.model = model
        self.navigate = navigate
        self.toggleSide = toggleSide
    }

    var store: SubscriptionStore { context.store }

    weak var root: Widget?
    weak var calendar: Widget?
    private var place: DayCardPlace?

    var openCard: DayCardPlace? {
        guard let day = model.selectedDay, let place, place.day == day else { return nil }
        return place
    }

    private var stripScrolledMonth: CalendarMonth?

    func claimStripScroll() -> Bool {
        guard stripScrolledMonth != model.month else { return false }
        stripScrolledMonth = model.month
        return true
    }

    func togglePaid(_ charge: Charge) {
        pulse.mark(charge)
        store.togglePaid(charge, today: model.today)
    }

    func edit(_ subscription: Subscription) {
        navigate(.editor(subscription))
    }

    func add(_ day: CalendarDay) {
        navigate(.adding(day))
    }

    func open(_ day: CalendarDay, charges: [Charge], from cell: Widget?) {
        guard let root, let bounds = cell?.frame(in: root), let calendar = calendar?.frame(in: root),
              let height = root.frame(in: root)?.height
        else { return }
        place = DayCardPlace(
            day: day, charges: charges,
            layout: DayCardLayout(
                day: CGPoint(x: bounds.midX, y: bounds.midY), calendar: calendar, height: height, count: charges.count))
        model.toggleSelection(of: day)
    }

    func drop(_ text: String, on day: CalendarDay) -> Bool {
        guard let drag = ChargeDragPayload.drag(from: text) else { return false }
        return model.proposeMove(of: drag, to: day, in: store.subscriptions)
    }

    func confirmMove() {
        guard let move = model.pendingMove else { return }
        store.save(move.result, editedFrom: move.subscription)
        model.finishMove()
    }

    func cancelMove() {
        model.finishMove()
    }
}
