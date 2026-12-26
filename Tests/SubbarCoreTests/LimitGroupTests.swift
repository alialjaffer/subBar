import Foundation
import Testing
@testable import SubbarCore

@Suite struct LimitGroupTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func group(_ id: String, used: Double, hoursLeft: Double = 10) -> LimitGroup {
        LimitGroup(
            id: id, name: id.uppercased(),
            meters: [UsageMeter(window: .weekly, percent: used, resetsAt: now + hoursLeft * 3600)])
    }

    private var report: UsageReport {
        UsageReport(groups: [group("a", used: 10), group("b", used: 100, hoursLeft: 1), group("c", used: 50)])
    }

    @Test func aPlanShowsTheFirstTwoGroupsUnlessItChooses() {
        #expect(report.shown([]).map(\.name) == ["A", "B"])
        #expect(report.shown(["c", "a"]).map(\.name) == ["C", "A"])
        #expect(report.shown(["b"]).map(\.name) == ["B"])
        #expect(report.shown(["gone"]).map(\.name) == ["A", "B"])
        #expect(report.shown(["a", "b", "c"]).count == LimitGroup.mostShown)
    }

    @Test func anEmptyGroupNeverBlocksTheOther() {
        let shown = report.shown([])
        #expect(shown[0].report.blockingMeter(at: now) == nil)
        #expect(shown[1].report.blockingMeter(at: now)?.window == .weekly)
    }

    @Test func oneGroupLooksLikeAPlainPlan() {
        let shown = UsageReport(groups: [group("a", used: 10)]).shown(["a"])
        #expect(shown.map(\.name) == [nil])
        #expect(shown[0].report.meters.map(\.percent) == [10])
    }

    @Test func aGroupThatHasResetIsFullAgain() throws {
        let later = try #require(report.current(at: now + 2 * 3600))
        #expect(later.shown([]).map { $0.report.meters.count } == [1, 1])
        #expect(later.groups[1].meters.map(\.percent) == [0])
        #expect(later.groups[1].meters.map(\.resetsAt) == [nil])
        #expect(report.current(at: now + 11 * 3600) == nil)
    }

    @Test func thePlansChoiceSurvivesASheet() throws {
        var item = Subscription(
            name: "Gemini", price: 20, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 1, day: 5), usage: .gemini)
        item.limitGroups = ["3p", "gemini"]
        let copy = try SheetImport(SubscriptionSheet.data(for: [item]), into: [], currency: "USD")
        #expect(copy.subscriptions == [item])
    }
}
