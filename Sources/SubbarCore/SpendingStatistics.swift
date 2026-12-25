import Foundation

public struct SpendingStatistics: Equatable, Sendable {
    public struct Amounts: Equatable, Sendable {
        public var soFar: Decimal = 0
        public var perYear: Decimal = 0
    }

    public struct Plan: Equatable, Identifiable, Sendable {
        public let subscription: Subscription
        public let amounts: Amounts

        public var id: Subscription.ID { subscription.id }
    }

    public struct Category: Equatable, Identifiable, Sendable {
        public let category: SubscriptionCategory
        public let amounts: Amounts

        public var id: SubscriptionCategory { category }
    }

    public let total: Amounts
    public let firstPayment: CalendarDay?
    public let plans: [Plan]
    public let categories: [Category]
    public let unconvertedCount: Int
    public let rates: ExchangeRates?

    public init(_ subscriptions: [Subscription], today: CalendarDay, using converter: CurrencyConverter) {
        var plans: [Plan] = []
        var categories: [SubscriptionCategory: Amounts] = [:]
        var total = Amounts()
        var unconverted = 0
        var usedRates: ExchangeRates?
        for subscription in subscriptions {
            guard let price = converter.price(of: subscription) else {
                unconverted += 1
                continue
            }
            if usedRates == nil, subscription.currency != converter.main { usedRates = converter.rates }
            let amounts = Amounts(
                soFar: price * Decimal(subscription.paidChargeCount(today: today)),
                perYear: YearForecast([subscription], from: today, using: converter).total)
            plans.append(Plan(subscription: subscription, amounts: amounts))
            categories[subscription.category ?? .other, default: Amounts()].soFar += amounts.soFar
            categories[subscription.category ?? .other, default: Amounts()].perYear += amounts.perYear
            total.soFar += amounts.soFar
            total.perYear += amounts.perYear
        }
        self.plans = plans
        self.categories = categories.map { Category(category: $0.key, amounts: $0.value) }
        self.total = total
        firstPayment = subscriptions.map(\.firstCharge).filter { $0 <= today }.min()
        unconvertedCount = unconverted
        rates = usedRates
    }
}

extension Subscription {
    func paidChargeCount(today: CalendarDay) -> Int {
        let lastMonth = max(today.calendarMonth, paymentMarks.last?.day.calendarMonth ?? today.calendarMonth)
        let span = firstCharge.calendarMonth.months(until: lastMonth)
        guard span >= 0 else { return 0 }
        return (0...span).reduce(0) { count, offset in
            count + chargeDays(in: firstCharge.calendarMonth.adding(months: offset)).count { isPaid(on: $0, today: today) }
        }
    }
}
