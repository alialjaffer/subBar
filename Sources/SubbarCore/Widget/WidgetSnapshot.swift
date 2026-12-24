import Foundation

public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public struct Usage: Codable, Equatable, Sendable {
        public let subscriptionID: Subscription.ID
        public let report: UsageReport

        public init(subscriptionID: Subscription.ID, report: UsageReport) {
            self.subscriptionID = subscriptionID
            self.report = report
        }
    }

    public let subscriptions: [Subscription]
    public let mainCurrency: String
    public let rates: ExchangeRates?
    public let firstWeekday: Int
    public let light: ThemeColors
    public let dark: ThemeColors
    public let style: ThemeStyle
    public let iconsFollowTheme: Bool
    public let usage: [Usage]

    public init(
        subscriptions: [Subscription], mainCurrency: String, rates: ExchangeRates?, firstWeekday: Int,
        theme: Theme, iconsFollowTheme: Bool = false, usage: [Usage]
    ) {
        self.subscriptions = subscriptions
        self.mainCurrency = mainCurrency
        self.rates = rates
        self.firstWeekday = firstWeekday
        light = theme.colors(for: .light)
        dark = theme.colors(for: .dark)
        style = theme.style
        self.iconsFollowTheme = iconsFollowTheme
        self.usage = usage
    }

    public var converter: CurrencyConverter { CurrencyConverter(main: mainCurrency, rates: rates) }

    public func nextCharges(from day: CalendarDay, limit: Int) -> [Charge] {
        var found: [Charge] = []
        for offset in 0..<12 where found.count < limit {
            found += subscriptions.charges(in: day.calendarMonth.adding(months: offset)).filter {
                $0.day >= day && !$0.isPaid(today: day)
            }
        }
        return Array(found.prefix(limit))
    }

    public func currentUsage(at date: Date) -> [(subscription: Subscription, report: UsageReport)] {
        usage.compactMap { entry in
            guard let subscription = subscriptions.first(where: { $0.id == entry.subscriptionID }) else { return nil }
            let meters = entry.report.meters.filter { ($0.resetsAt ?? .distantFuture) > date }
            guard !meters.isEmpty || entry.report.balance != nil || entry.report.credits != nil else { return nil }
            return (subscription, UsageReport(meters: meters, balance: entry.report.balance, credits: entry.report.credits))
        }
    }
}

public struct WidgetStore: Sendable {
    private let folder: URL

    public init(folder: URL = .subbarSupport) {
        self.folder = folder
    }

    public static var fromExtension: WidgetStore {
        let home = getpwuid(getuid()).flatMap { String(validatingCString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return WidgetStore(folder: URL(filePath: home).appending(path: "Library/Application Support/Subbar"))
    }

    public func save(_ snapshot: WidgetSnapshot) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(snapshot).write(to: file, options: .atomic)
    }

    public func load() -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    public func icon(for appID: Int) -> Data? {
        try? Data(contentsOf: folder.appending(path: "Icons/\(appID).png"))
    }

    private var file: URL { folder.appending(path: "widget.json") }
}

public enum WidgetKind {
    public static let charges = "charges"
    public static let limits = "limits"
}
