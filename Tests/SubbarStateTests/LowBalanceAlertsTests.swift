import Foundation
import SubbarCore
import Testing
@testable import SubbarState

@MainActor
private final class FakeNotifier: Notifier {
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
}

private struct Balance: UsageSource {
    let amount: Box<Decimal>
    func report() async throws -> UsageReport {
        UsageReport(meters: [], balance: .init(amount: amount.withValue { $0 }, currency: "USD"))
    }
}

@MainActor
@Suite struct LowBalanceAlertsTests {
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

    private func alerts() -> LowBalanceAlerts {
        LowBalanceAlerts(store: store, usage: usage, currency: currency, notifier: notifier, defaults: defaults)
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
