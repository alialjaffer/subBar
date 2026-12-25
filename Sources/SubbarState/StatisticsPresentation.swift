import Foundation
import SubbarCore

package enum StatisticsMeasure: Hashable, Sendable {
    case soFar, perYear
}

package enum StatisticsPresentation {
    package static let planLimit = 5

    package static func amount(_ amounts: SpendingStatistics.Amounts, _ measure: StatisticsMeasure) -> Decimal {
        measure == .soFar ? amounts.soFar : amounts.perYear
    }

    package static func ranked<Item>(
        _ items: [Item], by amounts: (Item) -> SpendingStatistics.Amounts, _ measure: StatisticsMeasure
    ) -> [Item] {
        items.filter { amount(amounts($0), measure) > 0 }
            .sorted { amount(amounts($0), measure) > amount(amounts($1), measure) }
    }

    package static func fraction(
        _ amounts: SpendingStatistics.Amounts, of largest: SpendingStatistics.Amounts?, _ measure: StatisticsMeasure
    ) -> Double {
        guard let largest, amount(largest, measure) > 0 else { return 0 }
        return NSDecimalNumber(decimal: amount(amounts, measure) / amount(largest, measure)).doubleValue
    }

    package static func share(
        _ amounts: SpendingStatistics.Amounts, of total: SpendingStatistics.Amounts, _ measure: StatisticsMeasure
    ) -> String? {
        guard amount(total, measure) > 0 else { return nil }
        let ratio = NSDecimalNumber(decimal: amount(amounts, measure) / amount(total, measure)).doubleValue
        return ratio.formatted(.percent.precision(.fractionLength(0)))
    }

    package static func caption(_ statistics: SpendingStatistics, _ measure: StatisticsMeasure) -> String {
        guard measure == .soFar else { return "due in the next 12 months" }
        guard let first = statistics.firstPayment else { return "Nothing paid yet" }
        return "paid since \(first.mediumLabel)"
    }

    package static func footnote(
        _ statistics: SpendingStatistics, now: Date = .now, timeZone: TimeZone = .current
    ) -> String {
        var note = "Worked out from today's prices."
        if statistics.unconvertedCount > 0 {
            note += " \(statistics.unconvertedCount) left out because the exchange rate is missing."
        }
        if let date = statistics.rates?.staleLabel(at: now, timeZone: timeZone) {
            note += " Exchange rates from \(date)."
        }
        return note
    }

    package static func accessibilityLabel(title: String, value: String, detail: String?) -> String {
        [title, value, detail].compactMap { $0 }.joined(separator: ", ")
    }
}
