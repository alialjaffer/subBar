import Foundation
import SubbarCore

enum ListsPreviewData {
    private struct Row {
        let name: String
        let cents: Int
        let cycle: BillingCycle
        let category: SubscriptionCategory
        let day: CalendarDay
    }

    private static let rows: [Row] = [
        Row(name: "The Economist", cents: 6490, cycle: .quarterly, category: .news, day: CalendarDay(year: 2024, month: 10, day: 15)),
        Row(name: "Zwift", cents: 1999, cycle: .monthly, category: .games, day: CalendarDay(year: 2023, month: 10, day: 7)),
        Row(name: "Xbox Game Pass", cents: 1799, cycle: .monthly, category: .games, day: CalendarDay(year: 2022, month: 10, day: 2)),
        Row(name: "TIDAL", cents: 1699, cycle: .monthly, category: .music, day: CalendarDay(year: 2021, month: 10, day: 19)),
        Row(name: "HBO Max", cents: 1099, cycle: .monthly, category: .video, day: CalendarDay(year: 2022, month: 10, day: 4)),
        Row(name: "Apple TV", cents: 999, cycle: .monthly, category: .video, day: CalendarDay(year: 2020, month: 10, day: 11)),
        Row(name: "Dropbox", cents: 11988, cycle: .yearly, category: .storage, day: CalendarDay(year: 2018, month: 4, day: 23)),
        Row(name: "Todoist", cents: 4800, cycle: .yearly, category: .work, day: CalendarDay(year: 2019, month: 3, day: 26)),
        Row(name: "Nintendo Switch Online", cents: 3499, cycle: .yearly, category: .games, day: CalendarDay(year: 2018, month: 7, day: 30)),
        Row(name: "Notion", cents: 1200, cycle: .monthly, category: .work, day: CalendarDay(year: 2024, month: 2, day: 2)),
        Row(name: "Headspace", cents: 6999, cycle: .yearly, category: .health, day: CalendarDay(year: 2021, month: 6, day: 14)),
        Row(name: "Duolingo", cents: 8388, cycle: .yearly, category: .learning, day: CalendarDay(year: 2022, month: 1, day: 9)),
    ]

    static func subscriptions() -> [Subscription] {
        rows.map { row in
            var subscription = Subscription(
                name: row.name,
                price: Decimal(row.cents) / 100,
                currency: "USD",
                cycle: row.cycle,
                firstCharge: row.day)
            subscription.category = row.category
            return subscription
        }
    }

    static var today: CalendarDay { CalendarDay(.now) }

    static func log(_ text: String) {
        FileHandle.standardError.write(Data((text + "\n").utf8))
    }
}
