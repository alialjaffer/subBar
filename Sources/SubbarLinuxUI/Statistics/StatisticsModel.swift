import Observation
import SubbarCore
import SubbarState

@MainActor
@Observable
final class StatisticsModel {
    let subscriptions: [Subscription]
    let today: CalendarDay
    var measure = StatisticsMeasure.soFar
    @ObservationIgnored weak var choice: SegmentedChoice<StatisticsMeasure>?
    @ObservationIgnored private var cache: (main: String, rates: ExchangeRates?, value: SpendingStatistics)?

    init(subscriptions: [Subscription], today: CalendarDay) {
        self.subscriptions = subscriptions
        self.today = today
    }

    func choose(_ value: StatisticsMeasure) {
        measure = value
        choice?.select(value)
    }

    func statistics(_ currency: CurrencyModel) -> SpendingStatistics {
        if let cache, cache.main == currency.main, cache.rates == currency.rates {
            return cache.value
        }
        let value = SpendingStatistics(subscriptions, today: today, using: currency.converter)
        cache = (currency.main, currency.rates, value)
        return value
    }
}
