import Foundation

public struct UsageMeter: Hashable, Codable, Sendable {
    public enum Window: Int, Codable, Sendable {
        case fiveHour, daily, weekly, monthly, total

        init?(minutes: Int) {
            switch minutes {
            case 300: self = .fiveHour
            case 1440: self = .daily
            case 10080: self = .weekly
            case 40320...44640: self = .monthly
            default: return nil
            }
        }

        init?(period: String) {
            switch period {
            case "daily": self = .daily
            case "weekly": self = .weekly
            case "monthly": self = .monthly
            default: return nil
            }
        }
    }

    public let window: Window
    public let percent: Double
    public let resetsAt: Date?

    public var remainingPercent: Double {
        min(max(100 - percent, 0), 100)
    }

    public init(window: Window, percent: Double, resetsAt: Date?) {
        self.window = window
        self.percent = percent
        self.resetsAt = resetsAt
    }

    func isRunning(at date: Date) -> Bool {
        (resetsAt ?? .distantFuture) > date
    }

    func current(at date: Date) -> UsageMeter {
        isRunning(at: date) ? self : UsageMeter(window: window, percent: 0, resetsAt: nil)
    }
}

public struct UsageReport: Equatable, Codable, Sendable {
    public struct Balance: Equatable, Codable, Sendable {
        public let amount: Decimal
        public let currency: String

        public init(amount: Decimal, currency: String) {
            self.amount = amount
            self.currency = currency
        }
    }

    public struct Credits: Equatable, Codable, Sendable {
        public let amount: Decimal?
        public let coversLimits: Bool

        public init(amount: Decimal?, coversLimits: Bool) {
            self.amount = amount
            self.coversLimits = coversLimits
        }
    }

    public let meters: [UsageMeter]
    public let groups: [LimitGroup]
    public let balance: Balance?
    public let credits: Credits?

    public init(groups: [LimitGroup], credits: Credits? = nil) {
        self.init(meters: groups.first?.meters ?? [], groups: groups, credits: credits)
    }

    public init(meters: [UsageMeter], balance: Balance? = nil, credits: Credits? = nil) {
        self.init(meters: meters, groups: [], balance: balance, credits: credits)
    }

    init(meters: [UsageMeter], groups: [LimitGroup], balance: Balance? = nil, credits: Credits? = nil) {
        self.meters = meters.sorted { $0.window.rawValue < $1.window.rawValue }
        self.groups = groups.count > 1 ? groups : []
        self.balance = balance
        self.credits = credits
    }
}

public protocol UsageSource: Sendable {
    func report() async throws -> UsageReport
}
