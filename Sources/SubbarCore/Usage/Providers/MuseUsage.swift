import Foundation

struct MuseUsage: UsageSource {
    private static let environment = ["MUSE_NO_AUTO_UPDATE": "1", "MUSE_LOGIN": "0", "NO_COLOR": "1"]

    let account: UsageAccount

    func report() async throws -> UsageReport {
        let tool = try account.tool()
        guard try await tool.hasCommand("usage", environment: Self.environment) else {
            throw UsageError.toolOutdated(.muse)
        }
        let result = try await tool.run(["usage", "--json"], environment: Self.environment)
        guard result.status == 0 else { throw UsageError.notSignedIn(.muse) }
        return try Self.report(from: result.output)
    }

    static func report(from data: Data) throws -> UsageReport {
        let response = try JSONDecoder().decode(Response.self, from: data)
        if response.reason == "not_logged_in" { throw UsageError.notSignedIn(.muse) }
        let meters = [
            meter(response.allowance?.window, defaultWindow: .fiveHour),
            meter(response.allowance?.weekly, defaultWindow: .weekly),
        ].compactMap { $0 }
        guard !meters.isEmpty else { throw UsageError.noAllowance(.muse) }
        return UsageReport(meters: meters)
    }

    private static func meter(_ period: Response.Period?, defaultWindow: UsageMeter.Window) -> UsageMeter? {
        guard let period else { return nil }
        guard let window = period.windowDurationMins.map(UsageMeter.Window.init(minutes:)) ?? defaultWindow else {
            return nil
        }
        return UsageMeter(
            window: window, percent: period.usedPercent,
            resetsAt: period.resetsAtMs.map { Date(timeIntervalSince1970: $0 / 1000) })
    }

    private struct Response: Decodable {
        struct Period: Decodable {
            let usedPercent: Double
            let resetsAtMs: Double?
            let windowDurationMins: Int?
        }
        struct Allowance: Decodable {
            let window: Period?
            let weekly: Period?
        }
        let allowance: Allowance?
        let reason: String?
    }
}
