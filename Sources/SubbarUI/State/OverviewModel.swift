import Observation
import SubbarCore

@MainActor
@Observable
final class OverviewModel {
    private(set) var today: CalendarDay
    private(set) var month: CalendarMonth
    private(set) var selectedDay: CalendarDay?
    private(set) var isMovingForward = true
    private(set) var pendingMove: ChargeMove?
    var order = ChargeOrder.date

    init(today: CalendarDay) {
        self.today = today
        month = today.calendarMonth
    }

    func show(_ target: CalendarMonth) {
        guard target != month else { return }
        isMovingForward = target > month
        month = target
        selectedDay = nil
    }

    func toggleSelection(of day: CalendarDay) {
        selectedDay = selectedDay == day ? nil : day
    }

    func clearSelection() {
        selectedDay = nil
    }

    func proposeMove(of drag: ChargeDrag, to day: CalendarDay, in subscriptions: [Subscription]) -> Bool {
        pendingMove = subscriptions.first { $0.id == drag.subscriptionID }
            .flatMap { ChargeMove(subscription: $0, from: drag.day, to: day) }
        return pendingMove != nil
    }

    func finishMove() {
        pendingMove = nil
        selectedDay = nil
    }

    func dayChanged(to newDay: CalendarDay) {
        let wasOnCurrentMonth = month == today.calendarMonth
        today = newDay
        if wasOnCurrentMonth { show(newDay.calendarMonth) }
    }

    func listedCharges(from charges: [Charge], using converter: CurrencyConverter) -> [Charge] {
        let visible = charges.filter { charge in
            if let selectedDay { return charge.day == selectedDay }
            return month != today.calendarMonth || !charge.isPaid(today: today)
        }
        return visible.sorted(by: order, using: converter)
    }
}
