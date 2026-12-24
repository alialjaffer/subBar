import Foundation

public struct PaymentMark: Codable, Hashable, Sendable {
    public let day: CalendarDay
    public let isPaid: Bool
}

extension Subscription {
    public func isPaid(on day: CalendarDay, today: CalendarDay) -> Bool {
        paymentMarks.first { $0.day == day }?.isPaid ?? (day < today)
    }

    public mutating func setPaid(_ isPaid: Bool, on day: CalendarDay, today: CalendarDay) {
        paymentMarks.removeAll { $0.day == day }
        guard isPaid != (day < today) else { return }
        paymentMarks.append(PaymentMark(day: day, isPaid: isPaid))
        paymentMarks.sort { $0.day < $1.day }
    }
}

extension Charge {
    public func isPaid(today: CalendarDay) -> Bool {
        subscription.isPaid(on: day, today: today)
    }
}
