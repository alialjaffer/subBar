import Observation
import SubbarCore

@MainActor
@Observable
final class OverviewModel {
    private(set) var today: CalendarDay
    private(set) var month: CalendarMonth
    private(set) var selectedDay: CalendarDay?
    private(set) var isMovingForward = true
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

    func dayChanged(to newDay: CalendarDay) {
        let wasOnCurrentMonth = month == today.calendarMonth
        today = newDay
        if wasOnCurrentMonth { show(newDay.calendarMonth) }
    }

    func listedCharges(from charges: [Charge], using converter: CurrencyConverter) -> [Charge] {
        let visible = charges.filter { charge in
            if let selectedDay { return charge.day == selectedDay }
            return month != today.calendarMonth || charge.day >= today
        }
        return visible.sorted(by: order, using: converter)
    }
}
