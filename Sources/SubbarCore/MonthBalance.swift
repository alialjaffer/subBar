import Foundation

public struct MonthBalance: Equatable, Sendable {
    public let month: CalendarMonth
    public let total: ChargeTotal
    public let remaining: ChargeTotal
    public let rates: ExchangeRates?

    public init(_ charges: [Charge], in month: CalendarMonth, today: CalendarDay, using converter: CurrencyConverter) {
        self.month = month
        total = charges.total(using: converter)
        remaining = charges.filter { !$0.isPaid(today: today) }.total(using: converter)
        rates = charges.lazy.compactMap { converter.ratesUsed(for: $0.subscription) }.first
    }

    public var isFullyPaid: Bool {
        total.amount > 0 && remaining.amount == 0 && remaining.unconvertedCount == 0
    }

    public var isPartlyPaid: Bool {
        !isFullyPaid && remaining.amount < total.amount
    }
}
