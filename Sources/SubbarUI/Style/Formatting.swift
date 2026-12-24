import Foundation
import SubbarCore

extension CalendarDay {
    var longLabel: String {
        date(timeZone: .gmt).formatted(
            .gregorian.weekday(.wide).month(.abbreviated).day())
    }
}

extension CalendarDay {
    var mediumLabel: String {
        date(timeZone: .gmt).formatted(.gregorian.month(.abbreviated).day().year())
    }
}

extension CalendarMonth {
    var name: String {
        firstDay.date(timeZone: .gmt).formatted(.gregorian.month(.wide))
    }
}

extension BillingCycle {
    var label: String { rawValue.capitalized }
}

extension ChargeOrder {
    var label: String { "By \(rawValue)" }
}

extension UsageProvider {
    var label: String {
        switch self {
        case .claude: "Claude"
        case .gemini: "Gemini (Antigravity)"
        case .openCodeGo: "OpenCode Go"
        }
    }

    var locationLabel: String {
        switch self {
        case .claude: "Claude folder"
        case .gemini: "agy location"
        case .openCodeGo: "Tool location"
        }
    }

    var explanation: String {
        switch self {
        case .claude: "Reads the 5-hour and weekly limits that Claude Code reports."
        case .gemini: "Asks the Antigravity CLI for your 5-hour and weekly Gemini limits. It reports no monthly limit."
        case .openCodeGo: "Uses your OpenCode Go key from OpenCode to ask opencode.ai for your limits."
        }
    }
}

extension UsageMeter.Window {
    var label: String {
        switch self {
        case .fiveHour: "5-hour"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }
}

enum WeekdayLabels {
    static func short(startingOn firstWeekday: Int) -> [String] {
        let symbols = localizedCalendar.shortStandaloneWeekdaySymbols
        return (0..<7).map { symbols[(firstWeekday - 1 + $0) % 7] }
    }

    static func full(_ weekday: Int) -> String {
        localizedCalendar.standaloneWeekdaySymbols[weekday - 1]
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
