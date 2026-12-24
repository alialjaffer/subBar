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
public final class LowBalanceAlerts {
    private static let sentKey = "lowBalanceAlerts"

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

    private func check(_ plans: [(Subscription, UsageMonitor.Reading?)]) async {
        let ids = Set(plans.filter { $0.0.warnBelow != nil }.map(\.0.id.uuidString))
        sent = sent.filter { ids.contains($0.key) }
        for (plan, reading) in plans {
            guard case .report(let report) = reading, let limit = plan.warnBelow, let balance = report.balance else {
                continue
            }
            let id = plan.id.uuidString, mark = "\(limit)"
            guard plan.isLow(report) else {
                sent[id] = nil
                continue
            }
            guard sent[id] != mark else { continue }
            sent[id] = mark
            let left = currency.format.string(balance.amount, in: balance.currency)
            let wanted = currency.format.string(limit, in: balance.currency)
            let isSent = await notifier.send(
                id: id, title: "\(plan.name) is running low", body: "\(left) left. Your warning is set to \(wanted).")
            if !isSent, sent[id] == mark { sent[id] = nil }
        }
    }
}
