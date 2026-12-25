import Foundation
import SubbarCore
import Testing
@testable import SubbarState

@MainActor
final class FakeNotifier: Notifier {
    var isOn: Bool? = true
    private(set) var bodies: [String] = []

    func isAllowed() async -> Bool? { isOn }

    func requestPermission() async -> Bool {
        isOn = true
        return true
    }

    func send(id: String, title: String, body: String) async -> Bool {
        guard isOn == true else { return false }
        bodies.append("\(title): \(body)")
        return true
    }

    var deliversWhenClosed = true
    private(set) var planned: [String: Date] = [:]

    func schedule(id: String, title: String, body: String, at date: Date) async -> Bool {
        guard isOn == true else { return false }
        planned[id] = date
        return true
    }

    func cancel(id: String) async { planned[id] = nil }
}

private struct Balance: UsageSource {
    let amount: Box<Decimal>
    func report() async throws -> UsageReport {
        UsageReport(meters: [], balance: .init(amount: amount.withValue { $0 }, currency: "USD"))
    }
}

private struct Meters: UsageSource {
    let used: Box<[Double]>
    func report() async throws -> UsageReport {
        let values = used.withValue { $0 }
        return UsageReport(meters: [
            UsageMeter(window: .fiveHour, percent: values[0], resetsAt: .now + 3600),
            UsageMeter(window: .weekly, percent: values[1], resetsAt: .now + 300_000),
        ])
    }
}

@MainActor
@Suite struct LowLimitAlertsTests {
    private let balance = Box<Decimal>(20)
    private let notifier = FakeNotifier()
    private let defaults = scratchDefaults()
    private let store: SubscriptionStore
    private let usage: UsageMonitor
    private let currency: CurrencyModel

    init() {
        var item = plan("OpenRouter", usage: .openRouter)
        item.warnBelow = 5
        store = SubscriptionStore(repository: FakeFile([item]), secrets: NoSecrets())
        usage = UsageMonitor { [balance] _ in Balance(amount: balance) }
        currency = CurrencyModel(
            cache: ExchangeRateCache(file: scratchFolder().appending(path: "rates.json")), defaults: scratchDefaults(),
            detected: "USD")
    }

    private func alerts() -> LowLimitAlerts {
        LowLimitAlerts(store: store, usage: usage, currency: currency, notifier: notifier, defaults: defaults)
    }

    private func read(_ amount: Decimal) async throws {
        balance.withValue { $0 = amount }
        await usage.refresh(store.usageAccounts, force: true)
        try await Task.sleep(for: .milliseconds(60))
    }

    @Test func eachDropWarnsOnce() async throws {
        let alerts = alerts()
        alerts.start()
        try await read(20)
        try await read(5)
        #expect(notifier.bodies.isEmpty)
        try await read(4)
        try await read(3)
        #expect(notifier.bodies.count == 1)
        #expect(notifier.bodies.first?.contains("OpenRouter is running low") == true)
        try await read(30)
        try await read(2)
        #expect(notifier.bodies.count == 2)
    }

    @Test func aRestartDoesNotRepeatAWarning() async throws {
        let first = alerts()
        first.start()
        try await read(4)
        let second = alerts()
        second.start()
        try await read(3)
        #expect(notifier.bodies.count == 1)
    }

    @Test func eachLimitOfAPlanWarnsOnItsOwn() async throws {
        var claude = plan("Claude", usage: .claude)
        claude.warnBelow = 10
        store.save(claude)
        let used = Box<[Double]>([50, 50])
        let usage = UsageMonitor { _ in Meters(used: used) }
        let alerts = LowLimitAlerts(store: store, usage: usage, currency: currency, notifier: notifier, defaults: defaults)
        alerts.start()
        func read(_ values: [Double]) async throws {
            used.withValue { $0 = values }
            await usage.refresh([try #require(claude.usageAccount)], force: true)
            try await Task.sleep(for: .milliseconds(60))
        }
        try await read([90, 50])
        #expect(notifier.bodies.isEmpty)
        try await read([95, 50])
        try await read([96, 92])
        #expect(notifier.bodies.count == 2)
        #expect(notifier.bodies[1].contains("Weekly limit: 8% left. It resets in"))
        try await read([0, 93])
        try await read([97, 94])
        #expect(notifier.bodies.count == 3)
    }

    @Test func theWarningWaitsForPermission() async throws {
        notifier.isOn = nil
        let alerts = alerts()
        alerts.start()
        try await read(4)
        #expect(notifier.bodies.isEmpty)
        await alerts.requestPermission()
        #expect(alerts.isAllowed == true)
        #expect(notifier.bodies.count == 1)
    }
}
