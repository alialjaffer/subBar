import Foundation
import os

struct CodexUsage: UsageSource {
    let account: UsageAccount

    func report() async throws -> UsageReport {
        let answer = OSAllocatedUnfairLock<Data?>(initialState: nil)
        let environment = try account.signInEnvironment()
        try await account.tool().converse(["app-server"], environment: environment, opening: [Self.initialize]) { line in
            switch try? JSONDecoder().decode(Envelope.self, from: line).id {
            case Self.initializeID: return .send([Self.initialized, Self.readLimits])
            case Self.readLimitsID:
                answer.withLock { $0 = line }
                return .finish
            default: return .wait
            }
        }
        guard let line = answer.withLock({ $0 }) else { throw UsageError.unavailable }
        return try Self.report(from: line)
    }

    static func report(from line: Data) throws -> UsageReport {
        guard let limits = try JSONDecoder().decode(Response.self, from: line).result?.rateLimits else {
            throw UsageError.notSignedIn(.chatGPT)
        }
        var meters = [limits.primary, limits.secondary].compactMap { limit -> UsageMeter? in
            guard let limit, let window = limit.windowDurationMins.flatMap(UsageMeter.Window.init(minutes:)) else {
                return nil
            }
            return UsageMeter(window: window, percent: limit.usedPercent, resetsAt: date(limit.resetsAt))
        }
        if let monthly = limits.individualLimit, monthly.limit != "unlimited",
           !meters.contains(where: { $0.window == .monthly }) {
            meters.append(
                UsageMeter(
                    window: .monthly, percent: 100 - monthly.remainingPercent, resetsAt: date(monthly.resetsAt)))
        }
        let credits = limits.credits?.remaining
        guard !meters.isEmpty || credits != nil else { throw UsageError.noAllowance(.chatGPT) }
        return UsageReport(meters: meters, credits: credits)
    }

    private static let initializeID = 0
    private static let readLimitsID = 1
    private static let initialize = Data(
        #"{"id":0,"method":"initialize","params":{"clientInfo":{"name":"subbar","title":"Subbar","version":"1.0.0"}}}"#.utf8)
    private static let initialized = Data(#"{"method":"initialized","params":{}}"#.utf8)
    private static let readLimits = Data(#"{"id":1,"method":"account/rateLimits/read"}"#.utf8)

    private static func date(_ seconds: TimeInterval?) -> Date? {
        seconds.map(Date.init(timeIntervalSince1970:))
    }

    private struct Envelope: Decodable {
        let id: Int?
    }

    private struct Response: Decodable {
        struct Limit: Decodable {
            let usedPercent: Double
            let windowDurationMins: Int?
            let resetsAt: TimeInterval?
        }
        struct Spending: Decodable {
            let limit: String
            let remainingPercent: Double
            let resetsAt: TimeInterval?
        }
        struct Credits: Decodable {
            let hasCredits: Bool
            let unlimited: Bool
            let balance: String?

            var remaining: UsageReport.Credits? {
                if unlimited { return .init(amount: nil, coversLimits: true) }
                guard hasCredits, let balance,
                      let amount = Decimal(string: balance, locale: Locale(identifier: "en_US_POSIX")), amount > 0
                else { return nil }
                return .init(amount: amount, coversLimits: true)
            }
        }
        struct Limits: Decodable {
            let primary: Limit?
            let secondary: Limit?
            let individualLimit: Spending?
            let credits: Credits?
        }
        struct Result: Decodable { let rateLimits: Limits }
        let result: Result?
    }
}
