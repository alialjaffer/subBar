import Foundation
import Observation
import SubbarCore

@MainActor
public protocol Notifier {
    func isAllowed() async -> Bool?
    func requestPermission() async -> Bool
    func send(id: String, title: String, body: String) async -> Bool
}

@MainActor
@Observable
public final class LowLimitAlerts {
    private static let sentKey = "lowLimitAlerts"

    package private(set) var isAllowed: Bool?

    @ObservationIgnored private var sent: [String: String] {
        didSet { if sent != oldValue { defaults.set(sent, forKey: Self.sentKey) } }
    }
    private let store: SubscriptionStore
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let notifier: any Notifier
    private let defaults: UserDefaults

    public init(
        store: SubscriptionStore, usage: UsageMonitor, currency: CurrencyModel, notifier: any Notifier,
        defaults: UserDefaults = .standard
    ) {
        self.store = store
        self.usage = usage
        self.currency = currency
        self.notifier = notifier
        self.defaults = defaults
        sent = defaults.dictionary(forKey: Self.sentKey) as? [String: String] ?? [:]
    }

    public func start() {
        let plans = withObservationTracking {
            store.trackedSubscriptions.map { ($0, $0.usageAccount.flatMap { usage.readings[$0] }) }
        } onChange: { [weak self] in
            Task { @MainActor in self?.start() }
        }
        Task { await check(plans) }
    }

    package func updatePermission() async {
        isAllowed = await notifier.isAllowed()
    }

    package func requestPermission() async {
        isAllowed = await notifier.requestPermission()
        await check(store.trackedSubscriptions.map { ($0, $0.usageAccount.flatMap { usage.readings[$0] }) })
    }

    private struct Warning {
        let id: String
        let body: String
    }

    private func check(_ plans: [(Subscription, UsageMonitor.Reading?)]) async {
        let watched = Set(plans.filter { $0.0.warnBelow != nil }.map(\.0.id.uuidString))
        sent = sent.filter { watched.contains(String($0.key.prefix { $0 != "/" })) }
        for (plan, reading) in plans {
            guard case .report(let report) = reading, let limit = plan.warnBelow else { continue }
            let warnings = warnings(for: plan, in: report, below: limit), mark = "\(limit)"
            let low = Set(warnings.map(\.id))
            sent = sent.filter { !$0.key.hasPrefix(plan.id.uuidString) || low.contains($0.key) }
            for warning in warnings where sent[warning.id] != mark {
                sent[warning.id] = mark
                let isSent = await notifier.send(
                    id: warning.id, title: "\(plan.name) is running low", body: warning.body)
                if !isSent, sent[warning.id] == mark { sent[warning.id] = nil }
            }
        }
    }

    private func warnings(for plan: Subscription, in report: UsageReport, below limit: Decimal) -> [Warning] {
        if let balance = report.balance, plan.hasLowBalance(report) {
            let left = currency.format.string(balance.amount, in: balance.currency)
            let wanted = currency.format.string(limit, in: balance.currency)
            return [Warning(id: "\(plan.id.uuidString)/balance", body: "\(left) left. Your warning is set to \(wanted).")]
        }
        return plan.lowMeters(in: report).map { meter in
            let reset = meter.timeLeftLabel(at: .now).map { " It resets in \($0)." } ?? ""
            return Warning(
                id: "\(plan.id.uuidString)/\(meter.window)", body: "\(meter.window.label) limit: \(meter.remainingLabel) left.\(reset)")
        }
    }
}
