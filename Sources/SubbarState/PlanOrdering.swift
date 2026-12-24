import Foundation
import SubbarCore

package struct PlanEntry: Identifiable, Equatable, Sendable {
    package let subscription: Subscription
    package let yearAhead: Decimal

    package init(subscription: Subscription, yearAhead: Decimal) {
        self.subscription = subscription
        self.yearAhead = yearAhead
    }

    package var id: Subscription.ID { subscription.id }
}

package enum PlanOrdering {
    package static func plans(
        _ subscriptions: [Subscription], today: CalendarDay, converter: CurrencyConverter
    ) -> [PlanEntry] {
        subscriptions
            .map { PlanEntry(subscription: $0, yearAhead: YearForecast([$0], from: today, using: converter).total) }
            .sorted { lhs, rhs in
                lhs.yearAhead == rhs.yearAhead
                    ? lhs.subscription.name < rhs.subscription.name
                    : lhs.yearAhead > rhs.yearAhead
            }
    }

    package static func detail(for subscription: Subscription, today: CalendarDay) -> String {
        guard let next = subscription.nextCharge(from: today) else { return "Ended" }
        return "\(subscription.cycle.label) · \(next.relativeLabel(to: today))"
    }
}
