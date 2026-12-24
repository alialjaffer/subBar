import Foundation
import Testing
@testable import SubbarCore

@Suite struct SheetTests {
    private func parse(_ text: String, into existing: [Subscription] = []) throws -> SheetImport {
        try SheetImport(Data(text.utf8), into: existing, currency: "SAR")
    }

    private var full: Subscription {
        var item = Subscription(
            name: "Say \"hi\", شكرا\nnow", badge: "WRK", price: Decimal(string: "15.49")!, currency: "USD",
            cycle: .yearly, firstCharge: CalendarDay(year: 2024, month: 2, day: 29),
            endDate: CalendarDay(year: 2027, month: 1, day: 1), appID: 42, usage: .openCodeGo, toolLocation: "/a b;c", signIn: "cred_1")
        item.category = .news
        item.clock = .weekly
        item.warnBelow = Decimal(string: "7.5")
        item.paymentMarks = [
            PaymentMark(day: CalendarDay(year: 2025, month: 2, day: 28), isPaid: false),
            PaymentMark(day: CalendarDay(year: 2027, month: 2, day: 28), isPaid: true),
        ]
        return item
    }

    @Test func everythingSurvivesTheRoundTrip() throws {
        let items = [full, Subscription(
            name: "Plain", price: 0, currency: "SAR", cycle: .weekly,
            firstCharge: CalendarDay(year: 2026, month: 12, day: 1))]
        let data = SubscriptionSheet.data(for: items)
        let fresh = try SheetImport(data, into: [], currency: "EUR")
        #expect(fresh.subscriptions == items)
        #expect(fresh.addedCount == 2)
        let again = try SheetImport(data, into: items, currency: "EUR")
        #expect(!again.hasChanges)
        #expect(again.unchangedCount == 2)
    }

    @Test func aHandwrittenSheetNeedsThreeColumns() throws {
        let sheet = try parse("Name;Price;First payment\r\nGym;99.5;2026-03-31\r\n;;\r\n")
        #expect(sheet.addedCount == 1)
        let gym = try #require(sheet.subscriptions.first)
        #expect((gym.name, gym.currency, gym.cycle) == ("Gym", "SAR", .monthly))
        #expect(gym.price == Decimal(string: "99.5"))
        #expect(try parse("name,price,first payment\nGym,99.5,2026-03-31", into: sheet.subscriptions).unchangedCount == 1)
    }

    @Test func missingColumnsKeepWhatIsThere() throws {
        let item = full
        let sheet = try parse("id,name,price,first payment\n\(item.id),New,20,2024-02-29", into: [item])
        var expected = item
        expected.name = "New"
        expected.price = 20
        #expect(sheet.subscriptions == [expected])
        #expect(sheet.updatedCount == 1)
    }

    @Test func aCopiedRowBecomesANewSubscription() throws {
        let id = UUID()
        let sheet = try parse("id,name,price,first payment\n\(id),A,1,2026-01-01\n\(id),B,2,2026-01-01")
        #expect(sheet.subscriptions.map(\.name) == ["A", "B"])
        #expect(Set(sheet.subscriptions.map(\.id)).count == 2)
    }

    @Test(arguments: [
        ("Gym,\"9,99\",2026-01-01,", "price"), ("Gym,-4,2026-01-01,", "price"), ("Gym,9,01/02/2026,", "first payment"),
        ("Gym,9,2026-02-30,", "first payment"), (",9,2026-01-01,", "name"), ("Gym,9,2026-01-01,2025-01-01", "end date"),
    ])
    func badValuesNameTheirRow(row: String, column: String) {
        #expect {
            try parse("name,price,first payment,end date\nOK,1,2026-01-01,\n\(row)")
        } throws: { error in
            guard case .badValue(row: 3, column: column, expected: _)? = error as? SheetError else { return false }
            return true
        }
    }

    @Test func aPlanYouAlreadyHaveIsNotAddedTwice() throws {
        let mine = Subscription(
            name: "OpenCode Go", price: 40, currency: "SAR", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 12, day: 30))
        let sheet = try parse(
            "name,price,currency,first payment\nopencode go,10,USD,2026-09-30\nSpotify,23.99,SAR,2027-01-14", into: [mine])
        #expect(sheet.lookalikes.map(\.new.name) == ["opencode go"])
        #expect(sheet.subscriptions.map(\.name) == ["OpenCode Go", "Spotify"])
        #expect(sheet.addedWithoutApp.count == 1)
        let all = sheet.adding(Set(sheet.lookalikes.map(\.id)))
        #expect(all.addedCount == 2)
        #expect(all.lookalikes.isEmpty)
        #expect(all.subscriptions.count == 3)
        #expect(all.addedWithoutApp.count == 2)
    }

    @Test func aSecondAccountIsStillNew() throws {
        var mine = Subscription(
            name: "ChatGPT", badge: "HOM", price: 20, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 3, day: 16), appID: 7)
        let twoRows = "name,price,currency,first payment,label\nChatGPT,20,USD,2026-03-16,HOM\nChatGPT,25,USD,2026-08-02,WRK"
        #expect(try parse(twoRows, into: [mine]).addedCount == 1)
        mine.badge = nil
        let sheet = try parse(twoRows, into: [mine])
        #expect((sheet.addedCount, sheet.lookalikes.count) == (1, 1))
    }

    @Test func theClosestPlanIsTheDuplicate() throws {
        let mine = Subscription(
            name: "OpenCode Go", price: 10, currency: "SAR", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 12, day: 30))
        let rows = ["OpenCode Go,40,2026-12-05", "OpenCode Go,10,2026-11-30"]
        for order in [rows, rows.reversed()] {
            let sheet = try parse("name,price,first payment\n" + order.joined(separator: "\n"), into: [mine])
            #expect(sheet.lookalikes.map(\.new.price) == [10])
            #expect(sheet.lookalikes.map(\.existing.id) == [mine.id])
            #expect(sheet.added.map(\.price) == [40])
        }
    }

    @Test func twoEqualPlansStayTwo() throws {
        let rows = "name,price,first payment\nOpenCode Go,10,2026-12-30\nOpenCode Go,10,2026-12-30"
        let first = try parse(rows)
        #expect(first.addedCount == 2)
        #expect(try parse(rows, into: first.subscriptions).unchangedCount == 2)
        #expect(try parse(rows, into: [first.subscriptions[0]]).addedCount == 1)
    }

    @Test func lookalikesAreChosenOneByOne() throws {
        let mine = ["Netflix", "Spotify"].map {
            Subscription(name: $0, price: 1, currency: "SAR", cycle: .monthly, firstCharge: CalendarDay(year: 2026, month: 1, day: 1))
        }
        let sheet = try parse("name,price,first payment\nNetflix,2,2026-02-02\nSpotify,3,2026-03-03", into: mine)
        #expect(!sheet.hasChanges)
        let chosen = sheet.adding([sheet.lookalikes[1].id])
        #expect(chosen.subscriptions.map(\.name) == ["Netflix", "Spotify", "Spotify"])
        #expect(chosen.lookalikes.map(\.new.name) == ["Netflix"])
    }

    @Test func theAppDecidesWhenBothHaveOne() throws {
        let mine = Subscription(
            name: "Music", price: 11, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 1, day: 1), appID: 7)
        let sheet = try parse(
            "name,price,first payment,app id\nMusic,5,2026-02-01,8\nTunes,6,2026-02-01,7", into: [mine])
        #expect(sheet.added.map(\.name) == ["Music"])
        #expect(sheet.lookalikes.map(\.new.name) == ["Tunes"])
    }

    @Test func otherFilesAreRefused() {
        #expect(throws: SheetError.missingColumn("name")) { try parse("") }
        #expect(throws: SheetError.missingColumn("price")) { try parse("name\nGym") }
    }
}
