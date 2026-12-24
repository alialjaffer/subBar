import Foundation
import Testing
@testable import SubbarCore

@Suite struct LimitClockTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func meter(_ window: UsageMeter.Window, used: Double = 0, hoursLeft: Double? = nil) -> UsageMeter {
        UsageMeter(window: window, percent: used, resetsAt: hoursLeft.map { now + $0 * 3600 })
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
        #expect(report.lowestMeter?.window == .monthly)
        #expect(UsageReport(meters: [], balance: .init(amount: 3, currency: "USD")).lowestMeter == nil)
    }

    @Test func olderSubscriptionsGetTheFiveHourClock() throws {
        let old = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"A","price":1,"cycle":"monthly","firstCharge":"2026-01-01"}"#
        #expect(try JSONDecoder().decode(Subscription.self, from: Data(old.utf8)).clock == .fiveHour)
    }
}
