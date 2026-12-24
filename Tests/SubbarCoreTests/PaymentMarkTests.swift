import Foundation
import Testing
@testable import SubbarCore

@Suite struct PaymentMarkTests {
    private let today = CalendarDay(year: 2026, month: 12, day: 24)

    private func day(_ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: 2026, month: month, day: day)
    }

    private var item: Subscription {
        Subscription(name: "A", price: 10, currency: "SAR", cycle: .monthly, firstCharge: day(1, 28))
    }

    @Test func daysThatPassedArePaidUntilSomebodyDisagrees() {
        var item = item
        #expect(item.isPaid(on: day(11, 28), today: today))
        #expect(!item.isPaid(on: day(12, 28), today: today))
        item.setPaid(false, on: day(11, 28), today: today)
        item.setPaid(true, on: day(12, 28), today: today)
        #expect(!item.isPaid(on: day(11, 28), today: today))
        #expect(item.isPaid(on: day(12, 28), today: today))
        item.setPaid(true, on: day(11, 28), today: today)
        item.setPaid(false, on: day(12, 28), today: today)
        #expect(item.paymentMarks.isEmpty)
    }

    @Test func payingEarlySettlesTheMonth() {
        var item = item
        item.setPaid(true, on: day(12, 28), today: today)
        let month = today.calendarMonth
        let balance = MonthBalance(
            [item].charges(in: month), in: month, today: today, using: CurrencyConverter(main: "SAR", rates: nil))
        #expect(balance.isFullyPaid)
    }

    @Test func aMarkMovesWithItsChargeAndIsSaved() throws {
        var item = item
        item.setPaid(true, on: day(12, 28), today: today)
        let moved = try #require(ChargeMove(subscription: item, from: day(12, 28), to: day(12, 30))?.result)
        #expect(moved.isPaid(on: day(12, 30), today: today))
        let copy = try JSONDecoder().decode(Subscription.self, from: JSONEncoder().encode(moved))
        #expect(copy == moved)
    }
}
