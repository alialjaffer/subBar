import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class ResetReminders {
    private static let savedKey = "resetReminders"
    private static let smallestMove: TimeInterval = 60

    package struct Reminder: Codable, Equatable {
        let plan: Subscription.ID
        let group: String
        let title: String
        var window: UsageMeter.Window
        var date: Date

        var body: String { "Ready again. The \(window.label.lowercased()) limit has reset." }
    }

    package private(set) var isAllowed: Bool?
    private var waiting: [String: Reminder] {
        didSet { if waiting != oldValue { save() } }
    }

    private let store: SubscriptionStore
    private let usage: UsageMonitor
    private let notifier: any Notifier
    private let defaults: UserDefaults

    public init(
        store: SubscriptionStore, usage: UsageMonitor, notifier: any Notifier, defaults: UserDefaults = .standard
    ) {
        self.store = store
        self.usage = usage
        self.notifier = notifier
        self.defaults = defaults
        waiting = defaults.data(forKey: Self.savedKey)
            .flatMap { try? JSONDecoder().decode([String: Reminder].self, from: $0) } ?? [:]
    }

    public func start() {
        Task {
            await resume()
            watch()
        }
    }

    package func isWaiting(for limits: ShownLimits, of plan: Subscription) -> Bool {
        waiting[Self.id(plan.id, limits.id)] != nil
    }

    package func toggle(_ limits: ShownLimits, of plan: Subscription) async {
        let id = Self.id(plan.id, limits.id)
        if waiting.removeValue(forKey: id) != nil {
            await notifier.cancel(id: id)
            return
        }
        guard let meter = limits.report.blockingMeter(at: .now), let date = meter.resetsAt else { return }
        let isOn = await notifier.requestPermission()
        isAllowed = isOn
        guard isOn else { return }
        let subject = limits.name.map { "\($0) in \(plan.name)" } ?? plan.name
        let reminder = Reminder(plan: plan.id, group: limits.id, title: subject, window: meter.window, date: date)
        waiting[id] = reminder
        await schedule(reminder, id: id)
    }

    package func hint(for limits: ShownLimits, of plan: Subscription) -> String {
        if isWaiting(for: limits, of: plan) { return "You will get a notification. Click to cancel." }
        return isAllowed == false ? "Notifications are off for subBar" : "Notify me when it's back"
    }

    private static func id(_ plan: Subscription.ID, _ group: String) -> String {
        "\(plan.uuidString)/\(group)/back"
    }

    private func schedule(_ reminder: Reminder, id: String) async {
        let isSet = await notifier.schedule(id: id, title: reminder.title, body: reminder.body, at: reminder.date)
        if !isSet, waiting[id] == reminder { waiting[id] = nil }
    }

    private func resume() async {
        for (id, reminder) in waiting {
            if reminder.date > .now {
                await schedule(reminder, id: id)
            } else {
                waiting[id] = nil
                if !notifier.deliversWhenClosed {
                    _ = await notifier.send(id: id, title: reminder.title, body: reminder.body)
                }
            }
        }
    }

    private func watch() {
        let plans = withObservationTracking {
            store.trackedSubscriptions.map { ($0, $0.usageAccount.flatMap { usage.readings[$0] }) }
        } onChange: { [weak self] in
            Task { @MainActor in self?.watch() }
        }
        Task { await follow(plans) }
    }

    private func follow(_ plans: [(Subscription, UsageMonitor.Reading?)]) async {
        for (id, reminder) in waiting {
            guard let (_, reading) = plans.first(where: { $0.0.id == reminder.plan }) else {
                waiting[id] = nil
                await notifier.cancel(id: id)
                continue
            }
            guard reminder.date > .now else {
                waiting[id] = nil
                continue
            }
            guard case .report(let report) = reading else { continue }
            let limits = report.groups.first { $0.id == reminder.group }.map { UsageReport(meters: $0.meters) } ?? report
            if let meter = limits.blockingMeter(at: .now), let date = meter.resetsAt {
                guard abs(date.timeIntervalSince(reminder.date)) > Self.smallestMove else { continue }
                var moved = reminder
                moved.window = meter.window
                moved.date = date
                waiting[id] = moved
                await schedule(moved, id: id)
            } else {
                waiting[id] = nil
                await notifier.cancel(id: id)
                _ = await notifier.send(id: id, title: reminder.title, body: reminder.body)
            }
        }
    }

    private func save() {
        defaults.save(try? JSONEncoder().encode(waiting), forKey: Self.savedKey)
    }
}
