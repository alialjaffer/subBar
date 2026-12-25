import Foundation
import SubbarCore

extension Subscription {
    var isExample: Bool {
        Self.examples(in: firstCharge.calendarMonth).contains { example in
            example.name == name && example.price == price && example.cycle == cycle
                && example.firstCharge == firstCharge && example.appID == appID
        }
    }

    var sharesAppWithExample: Bool {
        appID.map(Self.exampleApps.contains) ?? false
    }

    private static let exampleApps = Set(examples(in: CalendarMonth(year: 2000, month: 1)).compactMap(\.appID))

    static func examples(in month: CalendarMonth) -> [Subscription] {
        let rows: [(name: String, cents: Int, day: Int, appID: Int)] = [
            ("Notion", 1200, 2, 1_232_780_281),
            ("Google One", 299, 6, 1_451_784_328),
            ("Spotify", 1299, 18, 324_684_580),
            ("Figma", 1600, 21, 1_152_747_299),
            ("Dropbox", 1199, 24, 327_630_330),
            ("Netflix", 1799, 28, 363_590_051),
        ]
        return rows.map { row in
            Subscription(
                name: row.name,
                price: Decimal(row.cents) / 100,
                currency: "USD",
                cycle: .monthly,
                firstCharge: CalendarDay(year: month.year, month: month.month, day: row.day),
                appID: row.appID)
        }
    }
}
