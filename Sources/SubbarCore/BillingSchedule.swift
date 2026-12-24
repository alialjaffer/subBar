import Foundation

public struct Charge: Identifiable, Hashable, Sendable {
    public struct ID: Hashable, Sendable {
        let subscription: Subscription.ID
        let day: CalendarDay
    }

    public let subscription: Subscription
    public let day: CalendarDay

    public var id: ID { ID(subscription: subscription.id, day: day) }
}

public enum ChargeOrder: String, CaseIterable, Sendable {
    case date, price, name
}

extension Subscription {
    func chargeDays(in month: CalendarMonth) -> [CalendarDay] {
        guard hasCharges else { return [] }
        let days = cycle.monthInterval.map { monthlyChargeDays(in: month, interval: $0) }
            ?? weeklyChargeDays(in: month)
        guard let endDate else { return days }
        return days.filter { $0 <= endDate }
    }

    var lastCharge: CalendarDay? {
        guard let endDate, endDate >= firstCharge else { return nil }
        var month = endDate.calendarMonth
        while month > firstCharge.calendarMonth, chargeDays(in: month).isEmpty {
            month = month.adding(months: -1)
        }
        return chargeDays(in: month).last
    }

    private func weeklyChargeDays(in month: CalendarMonth) -> [CalendarDay] {
        guard firstCharge <= month.lastDay else { return [] }
        let elapsed = max(0, firstCharge.days(until: month.firstDay))
        let first = firstCharge.adding(days: (elapsed + 6) / 7 * 7)
        guard first <= month.lastDay else { return [] }
        return stride(from: first.day, through: month.dayCount, by: 7).map {
            CalendarDay(year: month.year, month: month.month, day: $0)
        }
    }

    private func monthlyChargeDays(in month: CalendarMonth, interval: Int) -> [CalendarDay] {
        let elapsed = firstCharge.calendarMonth.months(until: month)
        guard elapsed >= 0, elapsed.isMultiple(of: interval) else { return [] }
        let day = min(firstCharge.day, month.dayCount)
        return [CalendarDay(year: month.year, month: month.month, day: day)]
    }
}

extension Sequence where Element == Subscription {
    public func charges(in month: CalendarMonth) -> [Charge] {
        flatMap { subscription in
            subscription.chargeDays(in: month).map { Charge(subscription: subscription, day: $0) }
        }
        .sorted { ($0.day, $0.subscription.name) < ($1.day, $1.subscription.name) }
    }
}

extension Sequence where Element == Charge {
    public func total(using converter: CurrencyConverter) -> ChargeTotal {
        let prices = map { converter.price(of: $0.subscription) }
        return ChargeTotal(
            amount: prices.reduce(0) { $0 + ($1 ?? 0) },
            unconvertedCount: prices.count { $0 == nil })
    }

    public func sorted(by order: ChargeOrder, using converter: CurrencyConverter) -> [Charge] {
        sorted { lhs, rhs in
            let left = lhs.subscription, right = rhs.subscription
            if order == .price {
                let prices = (converter.price(of: left) ?? -1, converter.price(of: right) ?? -1)
                if prices.0 != prices.1 { return prices.0 > prices.1 }
            }
            if order != .name, lhs.day != rhs.day { return lhs.day < rhs.day }
            let names = left.name.localizedStandardCompare(right.name)
            if names != .orderedSame { return names == .orderedAscending }
            if lhs.day != rhs.day { return lhs.day < rhs.day }
            return left.id.uuidString < right.id.uuidString
        }
    }
}
