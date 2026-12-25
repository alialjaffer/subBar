import Foundation

package struct TitledMeter: Hashable {
    package let title: String
    package let meter: UsageMeter
}

extension Subscription {
    package func listedMeters(in report: UsageReport, at now: Date) -> [TitledMeter] {
        let limits = limits(in: report)
        let own = limits[0].report.meters.map { TitledMeter(title: $0.window.label, meter: $0) }
        let others = limits.dropFirst().compactMap { other in
            other.report.lowestMeter(at: now).map { TitledMeter(title: other.name ?? $0.window.label, meter: $0) }
        }
        return own + others
    }

    package func spokenLimits(in report: UsageReport, at now: Date, format: MoneyFormat) -> String {
        let balance = report.balance.map { "Balance \(format.string($0.amount, in: $0.currency))" }
        let meters = limits(in: report).flatMap { limits in
            limits.report.meters.map { meter in
                let group = limits.name.map { "\($0), " } ?? ""
                let reset = meter.timeLeftLabel(at: now).map { ", resets in \($0)" } ?? ""
                return "\(group)\(meter.window.label) \(meter.remainingLabel) remaining\(reset)"
            }
        }
        let credits = report.credits.map { "Credits \($0.label)" }
        return ([balance].compactMap { $0 } + meters + [credits].compactMap { $0 }).joined(separator: ". ")
    }
}
