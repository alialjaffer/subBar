import Foundation

extension CalendarDay {
    package var longLabel: String {
        date(timeZone: .gmt).formatted(
            .gregorian.weekday(.wide).month(.abbreviated).day())
    }
}

extension CalendarDay {
    package var fullLabel: String {
        date(timeZone: .gmt).formatted(.gregorian.weekday(.wide).month(.abbreviated).day().year())
    }

    package func relativeLabel(to today: CalendarDay) -> String {
        switch self {
        case today: "Today"
        case today.next: "Tomorrow"
        default: shortLabel
        }
    }

    package var shortLabel: String {
        date(timeZone: .gmt).formatted(.gregorian.weekday(.abbreviated).month(.abbreviated).day())
    }

    package var mediumLabel: String {
        date(timeZone: .gmt).formatted(.gregorian.month(.abbreviated).day().year())
    }
}

extension CalendarDay {
    package var weekdayLabel: String {
        date(timeZone: .gmt).formatted(.gregorian.weekday(.abbreviated))
    }
}

extension SubscriptionCategory {
    package var label: String {
        switch self {
        case .ai: "AI"
        case .video: "Video and TV"
        case .news: "News and books"
        default: rawValue.capitalized
        }
    }
}

extension CalendarMonth {
    package var name: String {
        firstDay.date(timeZone: .gmt).formatted(.gregorian.month(.wide))
    }

    package var shortName: String {
        firstDay.date(timeZone: .gmt).formatted(.gregorian.month(.abbreviated))
    }
}

extension BillingCycle {
    package var label: String { rawValue.capitalized }
}

extension ChargeOrder {
    package var label: String { "By \(rawValue)" }
}

extension UsageMeter.Window {
    package var label: String {
        switch self {
        case .fiveHour: "5-hour"
        case .daily: "Daily"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        case .total: "Limit"
        }
    }
}

extension UsageMeter.Window {
    package var shortLabel: String {
        switch self {
        case .fiveHour: "5h"
        case .daily: "Day"
        case .weekly: "Wk"
        case .monthly: "Mo"
        case .total: "Key"
        }
    }
}

extension UsageMeter {
    package func timeLeftLabel(at now: Date) -> String? {
        resetsAt.map {
            Duration.seconds(max(60, $0.timeIntervalSince(now))).formatted(
                .units(allowed: [.days, .hours, .minutes], width: .narrow, maximumUnitCount: 1))
        }
    }

    package var remainingLabel: String {
        (remainingPercent / 100).formatted(.percent.precision(.fractionLength(0)))
    }
}

extension UsageReport.Credits {
    package var label: String {
        guard let amount else { return "Unlimited" }
        return amount < 1 ? "<1" : amount.formatted(.number.precision(.fractionLength(0)))
    }
}

extension LimitClock {
    package var label: String {
        switch self {
        case .fiveHour: "5-hour"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        case .off: "Off"
        }
    }
}

package enum WeekdayLabels {
    package static func short(startingOn firstWeekday: Int) -> [String] {
        let symbols = localizedCalendar.shortStandaloneWeekdaySymbols
        return (0..<7).map { symbols[(firstWeekday - 1 + $0) % 7] }
    }

    package static func abbreviated(_ weekday: Int) -> String {
        localizedCalendar.shortStandaloneWeekdaySymbols[weekday - 1]
    }

    private static var localizedCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .current
        return calendar
    }
}

extension FormatStyle where Self == Date.FormatStyle {
    fileprivate static var gregorian: Date.FormatStyle {
        Date.FormatStyle(calendar: Calendar(identifier: .gregorian), timeZone: .gmt)
    }
}
