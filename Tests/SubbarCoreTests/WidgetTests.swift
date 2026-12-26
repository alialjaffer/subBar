import Foundation
import Testing
@testable import SubbarCore

@Suite struct WidgetTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: year, month: month, day: day)
    }

    private func snapshot(_ subscriptions: [Subscription], usage: [WidgetSnapshot.Usage] = []) throws -> WidgetSnapshot {
        let nord = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Resources/Themes/nord.json")
        return WidgetSnapshot(
            subscriptions: subscriptions, mainCurrency: "SAR", rates: nil, firstWeekday: 1,
            theme: try Theme(data: Data(contentsOf: nord), origin: .stock), usage: usage)
    }

    private func item(_ name: String, on first: CalendarDay) -> Subscription {
        Subscription(name: name, price: 1, currency: "SAR", cycle: .monthly, firstCharge: first)
    }

    @Test func nextChargesContinueIntoTheNextMonth() throws {
        let snapshot = try snapshot([item("A", on: day(2026, 12, 5)), item("B", on: day(2026, 12, 30))])
        let next = snapshot.nextCharges(from: day(2026, 12, 24), limit: 3)
        #expect(next.map(\.subscription.name) == ["B", "A", "B"])
        #expect(next.map(\.day) == [day(2026, 12, 30), day(2027, 1, 5), day(2027, 1, 30)])
        #expect(try self.snapshot([]).nextCharges(from: day(2026, 12, 24), limit: 3).isEmpty)
    }

    @Test func limitsThatHaveResetAreFullAgain() throws {
        let subscription = item("A", on: day(2026, 12, 5))
        let report = UsageReport(meters: [
            UsageMeter(window: .fiveHour, percent: 90, resetsAt: Date(timeIntervalSince1970: 100)),
            UsageMeter(window: .weekly, percent: 10, resetsAt: Date(timeIntervalSince1970: 900)),
        ])
        let snapshot = try snapshot([subscription], usage: [.init(subscriptionID: subscription.id, report: report)])
        #expect(snapshot.currentUsage(at: Date(timeIntervalSince1970: 50))[0].report.meters.count == 2)
        #expect(snapshot.currentUsage(at: Date(timeIntervalSince1970: 500))[0].report.meters.map(\.percent) == [0, 10])
        #expect(snapshot.currentUsage(at: Date(timeIntervalSince1970: 1000)).isEmpty)
    }

    @Test func creditsReachTheWidget() throws {
        let subscription = item("ChatGPT", on: day(2026, 1, 1))
        let report = UsageReport(
            meters: [UsageMeter(window: .fiveHour, percent: 100, resetsAt: Date(timeIntervalSince1970: 100))],
            credits: .init(amount: 640, coversLimits: true))
        let snapshot = try snapshot([subscription], usage: [.init(subscriptionID: subscription.id, report: report)])
        #expect(snapshot.currentUsage(at: Date(timeIntervalSince1970: 50))[0].report == report)
        #expect(snapshot.currentUsage(at: Date(timeIntervalSince1970: 500))[0].report.credits?.amount == 640)
    }

    @Test func snapshotsSurviveTheRoundTrip() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = WidgetStore(folder: folder)
        #expect(store.load() == nil)
        let original = try snapshot([item("A", on: day(2026, 12, 5))])
        try store.save(original)
        #expect(store.load() == original)
    }
}
