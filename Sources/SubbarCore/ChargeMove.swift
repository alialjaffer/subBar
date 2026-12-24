import Foundation

public struct ChargeMove: Equatable, Sendable {
    public let subscription: Subscription
    public let from: CalendarDay
    public let to: CalendarDay

    public init?(subscription: Subscription, from: CalendarDay, to: CalendarDay) {
        guard from != to, subscription.chargeDays(in: from.calendarMonth).contains(from) else { return nil }
        self.subscription = subscription
        self.from = from
        self.to = to
    }

    public var result: Subscription {
        var moved = subscription
        moved.firstCharge = newFirstCharge
        moved.endDate = subscription.lastCharge.map(shifted)
        moved.paymentMarks = subscription.paymentMarks
            .map { PaymentMark(day: shifted($0.day), isPaid: $0.isPaid) }
            .sorted { $0.day < $1.day }
        return moved
    }

    private func shifted(_ day: CalendarDay) -> CalendarDay {
        guard subscription.cycle.monthInterval != nil else { return day.adding(days: from.days(until: to)) }
        let month = day.calendarMonth.adding(months: from.calendarMonth.months(until: to.calendarMonth))
        return CalendarDay(year: month.year, month: month.month, day: min(to.day, month.dayCount))
    }

    private var newFirstCharge: CalendarDay {
        let first = subscription.firstCharge
        guard let interval = subscription.cycle.monthInterval else {
            return first.adding(days: from.days(until: to))
        }
        var month = first.calendarMonth.adding(months: from.calendarMonth.months(until: to.calendarMonth))
        while month.dayCount < to.day, month < to.calendarMonth {
            month = month.adding(months: interval)
        }
        return CalendarDay(year: month.year, month: month.month, day: to.day)
    }
}
