import Foundation
import Testing
@testable import SubbarCore

@Suite struct ChargeMoveTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: year, month: month, day: day)
    }

    private func move(
        _ cycle: BillingCycle, first: CalendarDay, from: CalendarDay, to: CalendarDay
    ) -> Subscription? {
        let item = Subscription(name: "A", price: 1, currency: "USD", cycle: cycle, firstCharge: first)
        return ChargeMove(subscription: item, from: from, to: to)?.result
    }

    @Test func monthlyMoveKeepsHistory() {
        let moved = move(.monthly, first: day(2026, 3, 18), from: day(2027, 1, 18), to: day(2027, 1, 20))
        #expect(moved?.firstCharge == day(2026, 3, 20))
    }

    @Test func moveToTheThirtyFirstLandsThere() {
        let moved = move(.monthly, first: day(2026, 2, 10), from: day(2027, 1, 10), to: day(2027, 1, 31))
        #expect(moved?.firstCharge == day(2026, 3, 31))
        #expect(moved?.chargeDays(in: CalendarMonth(year: 2027, month: 1)) == [day(2027, 1, 31)])
    }

    @Test(arguments: BillingCycle.allCases)
    func theDroppedDayIsAlwaysCharged(cycle: BillingCycle) {
        let first = day(2025, 1, 31)
        for offset in 0..<30 {
            let month = CalendarMonth(year: 2025, month: 1).adding(months: offset)
            let item = Subscription(name: "A", price: 1, currency: "USD", cycle: cycle, firstCharge: first)
            for from in item.chargeDays(in: month) {
                for to in month.weeks(startingOn: 2).joined() where to != from {
                    let moved = move(cycle, first: first, from: from, to: to)
                    #expect(moved?.chargeDays(in: to.calendarMonth).contains(to) == true)
                }
            }
        }
    }

    @Test(arguments: [BillingCycle.weekly, .monthly])
    func moveKeepsTheNumberOfInstalments(cycle: BillingCycle) {
        let item = Subscription(
            name: "BNPL", price: 1, currency: "USD", cycle: cycle,
            firstCharge: day(2027, 1, 10), endDate: day(2027, 4, 10))
        func count(_ item: Subscription) -> Int {
            (0..<12).reduce(0) { $0 + item.chargeDays(in: CalendarMonth(year: 2026, month: 10).adding(months: $1)).count }
        }
        for to in [day(2027, 1, 3), day(2027, 1, 25), day(2027, 2, 2)] {
            let moved = ChargeMove(subscription: item, from: day(2027, 1, 10), to: to)?.result
            #expect(moved.map(count) == count(item))
        }
    }

    @Test func refusesTheSameDayAndDaysWithoutACharge() {
        #expect(move(.monthly, first: day(2027, 1, 5), from: day(2027, 1, 5), to: day(2027, 1, 5)) == nil)
        #expect(move(.monthly, first: day(2027, 1, 5), from: day(2027, 1, 6), to: day(2027, 1, 7)) == nil)
    }
}
