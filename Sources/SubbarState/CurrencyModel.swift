import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class CurrencyModel {
    public private(set) var detected: String
    package var chosen: String? {
        didSet { defaults.save(chosen, forKey: PreferenceKey.currency) }
    }
    package private(set) var rates: ExchangeRates?

    private static let checkInterval = Duration.seconds(60 * 60)

    private let cache: ExchangeRateCache
    private let defaults: UserDefaults

    public init(
        cache: ExchangeRateCache = ExchangeRateCache(),
        defaults: UserDefaults = .standard,
        detected: String = HomeCurrency.detect()
    ) {
        self.cache = cache
        self.defaults = defaults
        self.detected = detected
        chosen = defaults.string(forKey: PreferenceKey.currency)
    }

    public var main: String { chosen ?? detected }
    package var converter: CurrencyConverter { CurrencyConverter(main: main, rates: rates) }
    package var format: MoneyFormat { MoneyFormat(main: main) }

    package func keepFresh(for currencies: Set<String>) async {
        var failures = 0
        while !Task.isCancelled {
            let home = HomeCurrency.detect()
            if home != detected { detected = home }
            var pause = Self.checkInterval
            if currencies.contains(where: { $0 != main }) {
                if rates == nil { rates = await cache.saved() }
                rates = await cache.rates()
                failures = rates?.isFresh(at: .now) == true ? 0 : failures + 1
                if failures > 0 { pause = RetryPolicy.background.delay(after: failures) }
            }
            try? await Task.sleep(for: pause)
        }
    }
}
