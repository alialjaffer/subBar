import Foundation

public struct CalendarMonth: Hashable, Comparable, Sendable {
    public static let maximumWeeks = 6

    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    public var firstDay: CalendarDay { CalendarDay(year: year, month: month, day: 1) }
    public var lastDay: CalendarDay { CalendarDay(year: year, month: month, day: dayCount) }

    public var dayCount: Int {
        switch month {
        case 2:
            let isLeap = year.isMultiple(of: 4) && (!year.isMultiple(of: 100) || year.isMultiple(of: 400))
            return isLeap ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    public func adding(months: Int) -> CalendarMonth {
        let index = year * 12 + (month - 1) + months
        return CalendarMonth(year: index / 12, month: index % 12 + 1)
    }

    func months(until other: CalendarMonth) -> Int {
        (other.year - year) * 12 + other.month - month
    }

    public func weeks(startingOn firstWeekday: Int) -> [[CalendarDay]] {
        let leading = (firstDay.weekday - firstWeekday + 7) % 7
        let weekCount = (leading + dayCount + 6) / 7
        let start = firstDay.adding(days: -leading)
        return (0..<weekCount).map { week in
            (0..<7).map { start.adding(days: week * 7 + $0) }
        }
    }

    public static func < (lhs: CalendarMonth, rhs: CalendarMonth) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}
