import Foundation

public enum ResetCaption {
    public static func text(resetsAt: Date?, now: Date) -> String {
        guard let resetsAt else { return " " }
        let timeLeft = Duration.seconds(max(60, resetsAt.timeIntervalSince(now))).formatted(
            .units(allowed: [.days, .hours, .minutes], width: .narrow, maximumUnitCount: 1))
        return "Resets in \(timeLeft)"
    }
}
