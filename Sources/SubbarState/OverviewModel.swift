import Observation
import SubbarCore

@MainActor
@Observable
package final class OverviewModel {
    package private(set) var today: CalendarDay
    package private(set) var month: CalendarMonth
    package private(set) var selectedDay: CalendarDay?
    package private(set) var isMovingForward = true
    package private(set) var pendingMove: ChargeMove?
    package var order = ChargeOrder.date

    package init(today: CalendarDay) {
        self.today = today
        month = today.calendarMonth
    }

    package func show(_ target: CalendarMonth) {
        guard target != month else { return }
        isMovingForward = target > month
        month = target
        selectedDay = nil
    }

    package func toggleSelection(of day: CalendarDay) {
        selectedDay = selectedDay == day ? nil : day
    }

    package func clearSelection() {
        selectedDay = nil
    }

    package func proposeMove(of drag: ChargeDrag, to day: CalendarDay, in subscriptions: [Subscription]) -> Bool {
        pendingMove = subscriptions.first { $0.id == drag.subscriptionID }
            .flatMap { ChargeMove(subscription: $0, from: drag.day, to: day) }
        return pendingMove != nil
    }

    package func finishMove() {
        pendingMove = nil
        selectedDay = nil
    }

    package func dayChanged(to newDay: CalendarDay) {
        let wasOnCurrentMonth = month == today.calendarMonth
        today = newDay
        if wasOnCurrentMonth { show(newDay.calendarMonth) }
    }

    package func chargesOnSelectedDay(from charges: [Charge]) -> [Charge] {
        guard let selectedDay else { return [] }
        return charges.filter { $0.day == selectedDay }
    }

    package func listedCharges(from charges: [Charge], using converter: CurrencyConverter) -> [Charge] {
        let visible = charges.filter { charge in
            return month != today.calendarMonth || !charge.isPaid(today: today)
        }
        return visible.sorted(by: order, using: converter)
    }
}
