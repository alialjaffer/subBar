import Foundation

public struct CalendarDay: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public init(_ date: Date, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year!, month: parts.month!, day: parts.day!)
    }

    public func date(timeZone: TimeZone = .current) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    public var calendarMonth: CalendarMonth {
        CalendarMonth(year: year, month: month)
    }

    var weekday: Int {
        Calendar.utcGregorian.component(.weekday, from: date(timeZone: .gmt))
    }

    public var next: CalendarDay { adding(days: 1) }

    func adding(days: Int) -> CalendarDay {
        let shifted = Calendar.utcGregorian.date(byAdding: .day, value: days, to: date(timeZone: .gmt))!
        return CalendarDay(shifted, timeZone: .gmt)
    }

    func days(until other: CalendarDay) -> Int {
        Calendar.utcGregorian.dateComponents(
            [.day], from: date(timeZone: .gmt), to: other.date(timeZone: .gmt)
        ).day!
    }

    public static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

extension CalendarDay: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let day = CalendarDay(text: text) else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Expected a yyyy-MM-dd date, found \(text)")
        }
        self = day
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}

extension CalendarDay {
    init?(text: String) {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              (1...12).contains(parts[1]),
              (1...CalendarMonth(year: parts[0], month: parts[1]).dayCount).contains(parts[2])
        else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    var text: String { String(format: "%04d-%02d-%02d", year, month, day) }
}

extension Calendar {
    static let utcGregorian: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}
