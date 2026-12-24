import Foundation
import Testing
@testable import SubbarCore

private actor Market: ExchangeRateSource {
    private(set) var calls = 0

    func ratesPerDollar() async throws -> [String: Decimal] {
        calls += 1
        try await Task.sleep(for: .milliseconds(50))
        return ["EUR": 0.9]
    }
}

@Suite struct SharedStateTests {
    private func cache(_ market: Market) -> ExchangeRateCache {
        ExchangeRateCache(file: .temporaryDirectory.appending(path: UUID().uuidString), source: market)
    }

    @Test func ratesAskedForTogetherAreFetchedOnce() async {
        let market = Market(), cache = cache(market)
        async let first = cache.rates()
        async let second = cache.rates()
        #expect(await first?.perDollar == second?.perDollar)
        #expect(await market.calls == 1)
    }

    @Test func ratesFromTheFutureAreFetchedAgain() async {
        let market = Market(), cache = cache(market)
        _ = await cache.rates(now: .now + 1_000_000)
        _ = await cache.rates(now: .now)
        #expect(await market.calls == 2)
    }

    @Test func anEditKeepsWhatWasFoundMeanwhile() {
        let original = Subscription(
            name: "Netflix", price: 9, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 1, day: 1))
        var current = original
        current.appID = 7
        current.category = .video
        var edited = original
        edited.price = 12
        #expect(edited.rebased(from: original, onto: current).appID == 7)
        #expect(edited.rebased(from: original, onto: current).category == .video)
        #expect(edited.rebased(from: original, onto: current).price == 12)
        edited.category = .work
        #expect(edited.rebased(from: original, onto: current).category == .work)
    }
}
