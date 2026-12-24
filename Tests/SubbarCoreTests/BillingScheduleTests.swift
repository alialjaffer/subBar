import Foundation
import Testing
@testable import SubbarCore

private func subscription(
    _ cycle: BillingCycle, from day: CalendarDay, name: String = "Test", price: Decimal = 10
) -> Subscription {
    Subscription(name: name, price: price, currency: "USD", cycle: cycle, firstCharge: day)
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(year: year, month: month, day: day)
}

@Suite struct BillingScheduleTests {
    @Test func monthlyChargeClampsToShortMonthsThenRecovers() {
        let item = subscription(.monthly, from: day(2027, 1, 31))
        #expect(item.chargeDays(in: CalendarMonth(year: 2027, month: 2)) == [day(2027, 2, 28)])
        #expect(item.chargeDays(in: CalendarMonth(year: 2028, month: 2)) == [day(2028, 2, 29)])
        #expect(item.chargeDays(in: CalendarMonth(year: 2027, month: 3)) == [day(2027, 3, 31)])
    }

    @Test(arguments: BillingCycle.allCases)
    func nothingIsChargedBeforeTheFirstCharge(cycle: BillingCycle) {
        let item = subscription(cycle, from: day(2027, 1, 15))
        #expect(item.chargeDays(in: CalendarMonth(year: 2026, month: 12)).isEmpty)
        #expect(item.chargeDays(in: CalendarMonth(year: 2026, month: 1)).isEmpty)
        #expect(item.chargeDays(in: CalendarMonth(year: 2027, month: 1)).first == day(2027, 1, 15))
    }

    @Test func weeklyChargesKeepTheirWeekdayAcrossMonths() {
        let item = subscription(.weekly, from: day(2026, 12, 24))
        #expect(item.chargeDays(in: CalendarMonth(year: 2026, month: 12)).map(\.day) == [24, 31])
        #expect(item.chargeDays(in: CalendarMonth(year: 2027, month: 1)).map(\.day) == [7, 14, 21, 28])
    }

    @Test func weeklyChargeOnTheFirstOfTheMonthIsIncluded() {
        let item = subscription(.weekly, from: day(2027, 1, 1))
        #expect(item.chargeDays(in: CalendarMonth(year: 2027, month: 1)).map(\.day) == [1, 8, 15, 22, 29])
    }

    @Test func quarterlyAndYearlySkipOtherMonths() {
        let quarterly = subscription(.quarterly, from: day(2026, 11, 5))
        #expect(quarterly.chargeDays(in: CalendarMonth(year: 2027, month: 1)).isEmpty)
        #expect(quarterly.chargeDays(in: CalendarMonth(year: 2027, month: 2)) == [day(2027, 2, 5)])
        let yearly = subscription(.yearly, from: day(2024, 2, 29))
        #expect(yearly.chargeDays(in: CalendarMonth(year: 2027, month: 2)) == [day(2027, 2, 28)])
        #expect(yearly.chargeDays(in: CalendarMonth(year: 2027, month: 3)).isEmpty)
    }

    @Test func nothingIsChargedAfterTheEndDate() {
        var item = subscription(.monthly, from: day(2026, 12, 15))
        item.endDate = day(2027, 3, 1)
        #expect(item.lastCharge == day(2027, 2, 15))
        #expect(item.chargeDays(in: CalendarMonth(year: 2027, month: 2)) == [day(2027, 2, 15)])
        #expect(item.chargeDays(in: CalendarMonth(year: 2027, month: 3)).isEmpty)
        item.endDate = day(2027, 3, 15)
        #expect(item.lastCharge == day(2027, 3, 15))
    }

    @Test func totalAndOrdering() {
        let items = [
            subscription(.monthly, from: day(2027, 1, 20), name: "B", price: Decimal(string: "0.10")!),
            subscription(.monthly, from: day(2027, 1, 25), name: "A", price: Decimal(string: "0.20")!),
        ]
        let charges = items.charges(in: CalendarMonth(year: 2027, month: 1))
        let converter = CurrencyConverter(main: "USD", rates: nil)
        #expect(charges.total(using: converter) == ChargeTotal(amount: Decimal(string: "0.30")!, unconvertedCount: 0))
        #expect(charges.map(\.subscription.name) == ["B", "A"])
        #expect(charges.sorted(by: .price, using: converter).map(\.subscription.name) == ["A", "B"])
        #expect(charges.sorted(by: .name, using: converter).map(\.subscription.name) == ["A", "B"])
    }
}

@Suite struct CalendarMonthTests {
    @Test func januaryGridStartsOnMonday() {
        let weeks = CalendarMonth(year: 2027, month: 1).weeks(startingOn: 2)
        #expect(weeks.count == 5)
        #expect(weeks[0].first == day(2026, 12, 28))
        #expect(weeks[4].last == day(2027, 1, 31))
    }

    @Test func gridAlwaysHoldsTheWholeMonth() {
        for offset in 0..<48 {
            for weekStart in 1...7 {
                let month = CalendarMonth(year: 2026, month: 1).adding(months: offset)
                let days = month.weeks(startingOn: weekStart).flatMap { $0 }
                #expect(days.filter { $0.calendarMonth == month }.count == month.dayCount)
                #expect(days.first?.weekday == weekStart)
            }
        }
    }

    @Test func monthArithmeticCrossesYears() {
        let december = CalendarMonth(year: 2026, month: 12)
        #expect(december.adding(months: 1) == CalendarMonth(year: 2027, month: 1))
        #expect(CalendarMonth(year: 2027, month: 1).adding(months: -1) == december)
    }
}

@Suite struct JSONFileRepositoryTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private var file: URL { folder.appending(path: "subscriptions.json") }

    @Test func savesAndLoads() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let repository = JSONFileRepository(file: file, fallbackCurrency: "SAR")
        #expect(try repository.load().isEmpty)
        let items = [subscription(.monthly, from: day(2027, 1, 2), price: Decimal(string: "12.99")!)]
        try repository.save(items)
        #expect(try repository.load() == items)
    }

    @Test func olderFilesTakeTheFallbackCurrency() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let json = """
            [{"id": "5E4F6E3C-7C5B-4C8E-9C11-0B6E6B1B7A10", "name": "Old", "price": 40,
            "cycle": "monthly", "firstCharge": "2026-12-30"}]
            """
        try Data(json.utf8).write(to: file)
        let loaded = try JSONFileRepository(file: file, fallbackCurrency: "SAR").load()
        #expect(loaded.map(\.currency) == ["SAR"])
        #expect(try JSONFileRepository(file: file, fallbackCurrency: "EUR").load().map(\.currency) == ["SAR"])
    }

    @Test func keepsAnUnreadableFile() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: file)
        let repository = JSONFileRepository(file: file, fallbackCurrency: "SAR")
        let error = #expect(throws: UnreadableFileError.self) { try repository.load() }
        let backup = try #require(error?.backup)
        #expect(try String(contentsOf: backup, encoding: .utf8) == "not json")
    }
}
