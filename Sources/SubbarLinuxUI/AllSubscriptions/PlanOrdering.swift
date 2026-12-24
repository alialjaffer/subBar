import Foundation
import SubbarCore

enum PlanOrdering {
    static func plans(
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

    static func detail(for subscription: Subscription, today: CalendarDay) -> String {
        guard let next = subscription.nextCharge(from: today) else { return "Ended" }
        return "\(subscription.cycle.label) · \(next.relativeLabel(to: today))"
    }
}
