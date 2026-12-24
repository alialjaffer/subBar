import Foundation

public enum LimitClock: String, Codable, CaseIterable, Sendable {
    case fiveHour, weekly, monthly, off

    fileprivate var window: UsageMeter.Window? {
        switch self {
        case .fiveHour: .fiveHour
        case .weekly: .weekly
        case .monthly: .monthly
        case .off: nil
        }
    }
}

extension UsageReport {
    public var lowestMeter: UsageMeter? {
        meters.min { $0.remainingPercent < $1.remainingPercent }
    }

    public func timeLeft(on clock: LimitClock, at now: Date) -> Double? {
        guard let window = clock.window else { return nil }
        let timed = meters.filter { $0.timeLeft(at: now) != nil }
        return (timed.first { $0.window == window } ?? timed.first)?.timeLeft(at: now)
    }
}

extension UsageMeter {
    public func timeLeft(at now: Date) -> Double? {
        guard let resetsAt, let start = window.start(endingAt: resetsAt) else { return nil }
        return min(max(resetsAt.timeIntervalSince(now) / resetsAt.timeIntervalSince(start), 0), 1)
    }
}

extension UsageMeter.Window {
    fileprivate func start(endingAt end: Date) -> Date? {
        switch self {
        case .fiveHour: end - 5 * 3600
        case .daily: end - 24 * 3600
        case .weekly: end - 7 * 24 * 3600
        case .monthly: Calendar(identifier: .gregorian).date(byAdding: .month, value: -1, to: end)
        case .total: nil
        }
    }
}
