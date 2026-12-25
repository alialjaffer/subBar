import Foundation

public struct ExchangeRates: Codable, Equatable, Sendable {
    private static let lifetime: TimeInterval = 24 * 60 * 60

    public let fetchedAt: Date
    let perDollar: [String: Decimal]

    public init(fetchedAt: Date, perDollar: [String: Decimal]) {
        self.fetchedAt = fetchedAt
        self.perDollar = perDollar.merging(["USD": 1]) { rate, _ in rate }
    }

    public func isFresh(at now: Date) -> Bool {
        (0..<Self.lifetime).contains(now.timeIntervalSince(fetchedAt))
    }

    public func staleLabel(at now: Date, timeZone: TimeZone = .current) -> String? {
        isFresh(at: now) ? nil : CalendarDay(fetchedAt, timeZone: timeZone).mediumLabel
    }

    func convert(_ amount: Decimal, from source: String, to target: String) -> Decimal? {
        guard let sourceRate = perDollar[source], let targetRate = perDollar[target], sourceRate > 0 else {
            return nil
        }
        return amount / sourceRate * targetRate
    }
}

public struct CurrencyConverter: Sendable {
    public let main: String
    public let rates: ExchangeRates?

    public init(main: String, rates: ExchangeRates?) {
        self.main = main
        self.rates = rates
    }

    public func price(of subscription: Subscription) -> Decimal? {
        guard subscription.currency != main else { return subscription.price }
        return rates?.convert(subscription.price, from: subscription.currency, to: main)
    }

    func ratesUsed(for subscription: Subscription) -> ExchangeRates? {
        guard subscription.currency != main, price(of: subscription) != nil else { return nil }
        return rates
    }
}

public struct ChargeTotal: Equatable, Sendable {
    public let amount: Decimal
    public let unconvertedCount: Int
}
