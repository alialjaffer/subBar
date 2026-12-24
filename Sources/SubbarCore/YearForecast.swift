import Foundation

public struct YearForecast: Equatable, Sendable {
    public struct Month: Equatable, Identifiable, Sendable {
        public let month: CalendarMonth
        public let amount: Decimal

        public var id: CalendarMonth { month }
    }

    public let months: [Month]

    public init(_ subscriptions: [Subscription], from today: CalendarDay, using converter: CurrencyConverter) {
        months = (0..<12).map { offset in
            let month = today.calendarMonth.adding(months: offset)
            let charges = subscriptions.charges(in: month).filter { $0.day >= today }
            return Month(month: month, amount: charges.total(using: converter).amount)
        }
    }

    public var total: Decimal { months.reduce(0) { $0 + $1.amount } }

    public var highest: Month? { months.max { $0.amount < $1.amount } }
}

extension Subscription {
    public func nextCharge(from day: CalendarDay) -> CalendarDay? {
        (0..<13).lazy
            .compactMap { offset in
                chargeDays(in: day.calendarMonth.adding(months: offset)).first { $0 >= day }
            }
            .first ?? (firstCharge > day ? firstCharge : nil)
    }
}
