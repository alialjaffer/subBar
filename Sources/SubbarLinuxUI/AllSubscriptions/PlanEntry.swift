import Foundation
import SubbarCore

struct PlanEntry: Identifiable, Equatable {
    let subscription: Subscription
    let yearAhead: Decimal

    var id: Subscription.ID { subscription.id }
}
