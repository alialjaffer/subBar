import Foundation
import SubbarCore
import Testing
@testable import SubbarState

private struct CountedRates: ExchangeRateSource {
    let counts: Counts

    func ratesPerDollar() async throws -> [String: Decimal] {
        _ = counts.add("rates")
        return ["EUR": 0.9, "SAR": 3.75]
    }
}

private struct StalledRates: ExchangeRateSource {
    func ratesPerDollar() async throws -> [String: Decimal] {
        try await Task.sleep(for: .seconds(60))
        return [:]
    }
}

private struct SlowLimits: UsageSource {
    let counts: Counts
    var delays: [Duration] = [.milliseconds(150)]

    func report() async throws -> UsageReport {
        let call = counts.add("limits")
        try await Task.sleep(for: delays[min(call, delays.count) - 1])
        return UsageReport(meters: [UsageMeter(window: .weekly, percent: Double(call), resetsAt: nil)])
    }
}

@MainActor @Suite struct BackgroundTests {
    private let counts = Counts()

    private func icons(_ shop: FakeShop) -> IconLibrary<FakeImage> {
        IconLibrary(catalog: shop, cache: IconCache(folder: scratchFolder(), catalog: shop))
    }

    private func currency(chosen: String? = nil) -> CurrencyModel {
        let defaults = scratchDefaults()
        defaults.set(chosen, forKey: PreferenceKey.currency)
        return CurrencyModel(
            cache: ExchangeRateCache(file: scratchFolder(), source: CountedRates(counts: counts)), defaults: defaults)
    }

    @Test(arguments: [nil, "USD"]) func nothingRestartsWhileNothingChanges(chosen: String?) async throws {
        let store = SubscriptionStore(repository: FakeFile([plan(currency: "XTS", appID: 1, usage: .deepSeek)]), secrets: NoSecrets())
        let shop = FakeShop()
        let usage = UsageMonitor { [counts] _ in SlowLimits(counts: counts) }
        let refresh = BackgroundRefresh(store: store, icons: icons(shop), usage: usage, currency: currency(chosen: chosen))
        refresh.start()
        try await Task.sleep(for: .milliseconds(60))
        for _ in 0..<10 {
            store.togglePaid(store.subscriptions.charges(in: testDay.calendarMonth)[0], today: testDay)
            try await Task.sleep(for: .milliseconds(20))
        }
        try await Task.sleep(for: .milliseconds(300))
        #expect(counts["limits"] == 1)
        #expect(counts["rates"] == 1)
        #expect(shop.counts["lookup"] <= 2)
        let account = try #require(store.usageAccounts.first)
        guard case .report = usage.readings[account] else {
            Issue.record("The limits were lost: \(String(describing: usage.readings[account]))")
            return
        }
    }

    @Test func savedRatesShowWhileNewOnesLoad() async throws {
        let file = scratchFolder()
        let old = ExchangeRates(fetchedAt: Date(timeIntervalSince1970: 1_000_000), perDollar: ["SAR": 4])
        try JSONEncoder().encode(old).write(to: file)
        let model = CurrencyModel(
            cache: ExchangeRateCache(file: file, source: StalledRates()), defaults: scratchDefaults(), detected: "SAR")
        model.chosen = "SAR"
        let loop = Task { await model.keepFresh(for: ["USD"]) }
        for _ in 0..<500 where model.rates == nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(model.rates == old)
        loop.cancel()
    }

    @Test func stoppingTheLoopDoesNotSpoilAReadInProgress() async throws {
        let account = UsageAccount(provider: .deepSeek, subscriptionID: UUID())
        let usage = UsageMonitor { [counts] _ in SlowLimits(counts: counts) }
        let loop = Task { await usage.keepFresh([account]) }
        try await Task.sleep(for: .milliseconds(40))
        loop.cancel()
        try await Task.sleep(for: .milliseconds(300))
        #expect(usage.readings[account] == .report(UsageReport(meters: [UsageMeter(window: .weekly, percent: 1, resetsAt: nil)])))
    }

    @Test func anOldAnswerNeverReplacesANewerOne() async throws {
        let account = UsageAccount(provider: .deepSeek, subscriptionID: UUID())
        let usage = UsageMonitor { [counts] _ in SlowLimits(counts: counts, delays: [.milliseconds(250), .milliseconds(20)]) }
        async let old: Void = usage.refresh([account])
        try await Task.sleep(for: .milliseconds(40))
        await usage.refresh([account], force: true)
        await old
        #expect(usage.readings[account] == .report(UsageReport(meters: [UsageMeter(window: .weekly, percent: 2, resetsAt: nil)])))
    }

    @Test func aRemovedAccountLeavesNoReading() async throws {
        let account = UsageAccount(provider: .deepSeek, subscriptionID: UUID())
        let usage = UsageMonitor { [counts] _ in SlowLimits(counts: counts) }
        async let read: Void = usage.refresh([account])
        try await Task.sleep(for: .milliseconds(40))
        await usage.keepFresh([])
        await read
        #expect(usage.readings.isEmpty)
    }

    @Test func iconsReportWhetherTheyAreComplete() async {
        let shop = FakeShop(failures: 1), icons = icons(shop)
        #expect(await !icons.sync(with: [1]))
        #expect(await icons.sync(with: []))
    }

    @Test func onlyAFewTintsAreKept() {
        var icons = TintedIcons<FakeImage>()
        var made = 0
        for step in 0..<50 {
            let tint = IconTint(shadow: HexColor(String(format: "#%06X", step))!, highlight: HexColor("#FFFFFF")!)
            for id in 1...4 {
                for _ in 0..<2 { _ = icons.image(for: id, tint: tint) { made += 1; return FakeImage() } }
            }
        }
        #expect(made == 200)
        #expect(icons.count == TintedIcons<FakeImage>.keptTints * 4)
    }
}
