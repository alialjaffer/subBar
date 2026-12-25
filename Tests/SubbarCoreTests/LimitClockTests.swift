import Foundation
import Testing
@testable import SubbarCore

@Suite struct LimitClockTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func meter(_ window: UsageMeter.Window, used: Double = 0, hoursLeft: Double? = nil) -> UsageMeter {
        UsageMeter(window: window, percent: used, resetsAt: hoursLeft.map { now + $0 * 3600 })
    }

    @Test(arguments: [(0.0, 0), (0.01, 1), (0.5, 15), (1, 30), (1.5, 30), (-0.2, 0)])
    func theRingShowsTheTimeLeft(timeLeft: Double, lit: Int) {
        let ring = LimitRing(timeLeft: timeLeft)
        #expect(ring.lit == lit)
        #expect((0..<LimitRing.notches).count { ring.isLit($0) } == lit)
    }

    @Test func theEdgeFadesBackFromTheLastLitNotch() {
        let ring = LimitRing(timeLeft: 0.5)
        #expect(ring.edge(at: 14) == 0)
        #expect(ring.edge(at: 15) == 1)
        #expect(ring.edge(at: 18) == 0.5)
        #expect(ring.edge(at: 21) == 0)
        #expect((0..<LimitRing.notches).allSatisfy { LimitRing(timeLeft: 0).edge(at: $0) == 0 })
    }

    @Test func theClockFollowsTheChosenLimit() {
        let report = UsageReport(meters: [meter(.weekly, hoursLeft: 42), meter(.fiveHour, hoursLeft: 4)])
        #expect(report.timeLeft(on: .fiveHour, at: now) == 0.8)
        #expect(report.timeLeft(on: .weekly, at: now) == 0.25)
        #expect(report.timeLeft(on: .off, at: now) == nil)
    }

    @Test func aMissingLimitFallsBackToTheShortestWithAReset() {
        let report = UsageReport(meters: [meter(.fiveHour), meter(.monthly, hoursLeft: 24), meter(.weekly, hoursLeft: 84)])
        #expect(report.timeLeft(on: .fiveHour, at: now) == 0.5)
        #expect(UsageReport(meters: [meter(.total, used: 63)]).timeLeft(on: .fiveHour, at: now) == nil)
    }

    @Test(arguments: [(-1.0, 0.0), (0, 0), (9, 1)])
    func timeLeftStaysWithinTheWindow(hours: Double, expected: Double) {
        #expect(meter(.fiveHour, hoursLeft: hours).timeLeft(at: now) == expected)
    }

    @Test func theLowestLimitIsTheOneThatStopsYou() {
        let report = UsageReport(meters: [meter(.fiveHour, used: 18), meter(.weekly, used: 39), meter(.monthly, used: 92)])
        #expect(report.lowestMeter(at: now)?.window == .monthly)
        #expect(UsageReport(meters: [], balance: .init(amount: 3, currency: "USD")).lowestMeter(at: now) == nil)
    }

    @Test func anEmptyLimitTakesOverTheClock() {
        let month = meter(.monthly, used: 100, hoursLeft: 144)
        let report = UsageReport(meters: [
            meter(.fiveHour, used: 100, hoursLeft: 5), meter(.weekly, used: 20, hoursLeft: 100), month,
        ])
        #expect(report.blockingMeter(at: now) == month)
        #expect(report.lowestMeter(at: now) == month)
        #expect(report.timeLeft(on: .fiveHour, at: now) == month.timeLeft(at: now))
        #expect(report.timeLeft(on: .off, at: now) == nil)
    }

    @Test func aLimitThatHasResetBlocksNothing() {
        let report = UsageReport(meters: [meter(.fiveHour, hoursLeft: 2.5), meter(.weekly, used: 100, hoursLeft: -1)])
        #expect(report.blockingMeter(at: now) == nil)
        #expect(report.timeLeft(on: .fiveHour, at: now) == 0.5)
    }

    @Test func usageWithoutPaymentsNeverReachesTheCalendar() throws {
        var item = Subscription(
            name: "OpenRouter", price: 0, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 1, day: 5), usage: .openRouter)
        item.hasCharges = false
        #expect([item].charges(in: CalendarMonth(year: 2026, month: 3)).isEmpty)
        #expect(item.nextCharge(from: CalendarDay(year: 2025, month: 1, day: 1)) == nil)
        let copy = try SheetImport(SubscriptionSheet.data(for: [item]), into: [], currency: "SAR")
        #expect(copy.subscriptions == [item])
    }

    @Test func olderSubscriptionsGetTheFiveHourClock() throws {
        let old = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"A","price":1,"cycle":"monthly","firstCharge":"2026-01-01"}"#
        #expect(try JSONDecoder().decode(Subscription.self, from: Data(old.utf8)).clock == .fiveHour)
    }
}
