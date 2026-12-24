import SubbarCore

package struct ChargeDrag: Codable {
    package let subscriptionID: Subscription.ID
    package let day: CalendarDay

    package init(_ charge: Charge) {
        subscriptionID = charge.subscription.id
        day = charge.day
    }
}
