import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class CurrencyModel {
    public private(set) var detected: String
    var chosen: String? {
        didSet { defaults.set(chosen, forKey: PreferenceKey.currency) }
    }
    private(set) var rates: ExchangeRates?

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
    var converter: CurrencyConverter { CurrencyConverter(main: main, rates: rates) }
    var format: MoneyFormat { MoneyFormat(main: main) }

    func keepFresh(for currencies: Set<String>) async {
        while !Task.isCancelled {
            detected = HomeCurrency.detect()
            if currencies.contains(where: { $0 != main }) {
                rates = await cache.rates()
            }
            try? await Task.sleep(for: Self.checkInterval)
        }
    }
}
