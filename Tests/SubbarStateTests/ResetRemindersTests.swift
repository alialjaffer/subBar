import Foundation
import SubbarCore
import Testing
@testable import SubbarState

private struct Groups: UsageSource {
    let report: Box<UsageReport>
    func report() async throws -> UsageReport { report.withValue { $0 } }
}

@MainActor
@Suite struct ResetRemindersTests {
    private let notifier = FakeNotifier()
    private let defaults = scratchDefaults()
    private let report = Box(UsageReport(meters: []))
    private let gemini = plan("Gemini", usage: .gemini)
    private let store: SubscriptionStore
    private let usage: UsageMonitor

    init() {
        store = SubscriptionStore(repository: FakeFile([gemini]), secrets: NoSecrets())
        usage = UsageMonitor { [report] _ in Groups(report: report) }
    }

    private func reminders() -> ResetReminders {
        ResetReminders(store: store, usage: usage, notifier: notifier, defaults: defaults)
    }

    private func read(own: Double = 10, other: Double, hoursLeft: Double = 5) async throws {
        func group(_ id: String, _ name: String, _ used: Double) -> LimitGroup {
            LimitGroup(id: id, name: name, meters: [
                UsageMeter(window: .weekly, percent: used, resetsAt: .now + hoursLeft * 3600)
            ])
        }
        report.withValue {
            $0 = UsageReport(groups: [group("gemini", "Gemini", own), group("3p", "Claude and GPT", other)])
        }
        await usage.refresh(store.usageAccounts, force: true)
        try await Task.sleep(for: .milliseconds(60))
    }

    private func shown() throws -> [ShownLimits] {
        guard case .report(let report) = usage.readings[try #require(gemini.usageAccount)] else { return [] }
        return gemini.limits(in: report)
    }

    @Test func eachGroupHasItsOwnReminder() async throws {
        let reminders = reminders()
        reminders.start()
        try await read(own: 100, other: 100)
        let shown = try shown()
        await reminders.toggle(shown[1], of: gemini)
        #expect(!reminders.isWaiting(for: shown[0], of: gemini))
        #expect(reminders.isWaiting(for: shown[1], of: gemini))
        #expect(notifier.planned.count == 1)
        await reminders.toggle(shown[1], of: gemini)
        #expect(notifier.planned.isEmpty)
    }

    @Test func aLimitWithRoomLeftNeedsNoReminder() async throws {
        let reminders = reminders()
        try await read(other: 90)
        await reminders.toggle(try shown()[1], of: gemini)
        #expect(notifier.planned.isEmpty)
    }

    @Test func aMovedResetMovesTheReminder() async throws {
        let reminders = reminders()
        reminders.start()
        try await read(other: 100, hoursLeft: 5)
        await reminders.toggle(try shown()[1], of: gemini)
        try await read(other: 100, hoursLeft: 9)
        let planned = try #require(notifier.planned.values.first)
        #expect(abs(planned.timeIntervalSinceNow - 9 * 3600) < 60)
        #expect(notifier.bodies.isEmpty)
    }

    @Test func aLimitThatIsBackEarlyIsToldAtOnce() async throws {
        let reminders = reminders()
        reminders.start()
        try await read(other: 100)
        await reminders.toggle(try shown()[1], of: gemini)
        try await read(other: 0)
        try await read(other: 100)
        #expect(notifier.bodies == ["Claude and GPT in Gemini: Ready again. The weekly limit has reset."])
        #expect(notifier.planned.isEmpty)
    }

    @Test func aRestartKeepsTheReminder() async throws {
        try await read(other: 100)
        await reminders().toggle(try shown()[1], of: gemini)
        let second = reminders()
        second.start()
        try await Task.sleep(for: .milliseconds(60))
        #expect(second.isWaiting(for: try shown()[1], of: gemini))
        #expect(notifier.planned.count == 1)
    }

    @Test(arguments: [(true, 0), (false, 1)])
    func aReminderMissedWhileClosedIsSentOnlyIfNobodyElseDid(deliversWhenClosed: Bool, sent: Int) async throws {
        notifier.deliversWhenClosed = deliversWhenClosed
        let missed = ResetReminders.Reminder(
            plan: gemini.id, group: "3p", title: "Gemini", window: .weekly, date: .now - 60)
        defaults.set(try JSONEncoder().encode(["id": missed]), forKey: "resetReminders")
        let reminders = reminders()
        reminders.start()
        try await Task.sleep(for: .milliseconds(200))
        #expect(notifier.bodies.count == sent)
    }

    @Test func aDeletedPlanForgetsItsReminder() async throws {
        let reminders = reminders()
        reminders.start()
        try await read(other: 100)
        await reminders.toggle(try shown()[1], of: gemini)
        store.delete(gemini.id)
        try await Task.sleep(for: .milliseconds(60))
        #expect(notifier.planned.isEmpty)
    }

    @Test func refusedPermissionSetsNothing() async throws {
        let quiet = RefusingNotifier()
        let reminders = ResetReminders(store: store, usage: usage, notifier: quiet, defaults: defaults)
        try await read(other: 100)
        let limits = try shown()[1]
        await reminders.toggle(limits, of: gemini)
        #expect(!reminders.isWaiting(for: limits, of: gemini))
        #expect(reminders.isAllowed == false)
    }
}

@MainActor
private final class RefusingNotifier: Notifier {
    let deliversWhenClosed = true
    func isAllowed() async -> Bool? { false }
    func requestPermission() async -> Bool { false }
    func send(id: String, title: String, body: String) async -> Bool { false }
    func schedule(id: String, title: String, body: String, at date: Date) async -> Bool { false }
    func cancel(id: String) async {}
}
