import Foundation

struct AntigravityUsage: UsageSource {
    let account: UsageAccount

    func report() async throws -> UsageReport {
        let tool = try account.tool()
        let usage = try await tool.run(["usage", "--json"], environment: Self.environment)
        guard usage.status == 0 else { throw UsageError.notSignedIn(.gemini) }
        let limits = try Self.report(from: usage.output)
        let credits = try? await tool.run(
            ["-p", "/credits", "--output-format", "json"], environment: Self.environment)
        return UsageReport(meters: limits.meters, credits: credits.flatMap { Self.credits(from: $0.output) })
    }

    private static let environment = ["AGY_CLI_DISABLE_AUTO_UPDATE": "true"]

    static func credits(from data: Data) -> UsageReport.Credits? {
        guard let amount = try? JSONDecoder().decode(CreditReport.self, from: data).command.data.remaining_credits,
              amount > 0
        else { return nil }
        return .init(amount: amount, coversLimits: false)
    }

    static func report(from data: Data) throws -> UsageReport {
        let buckets = try JSONDecoder().decode(Report.self, from: data).command.data.groups.flatMap(\.buckets)
        let meters = try buckets.compactMap { bucket -> UsageMeter? in
            guard bucket.id.hasPrefix("gemini-"), bucket.disabled != true,
                  let window = bucket.meterWindow, let remaining = bucket.remaining_fraction,
                  let reset = bucket.reset_time
            else { return nil }
            return UsageMeter(
                window: window, percent: (1 - remaining) * 100, resetsAt: try Date(isoTimestamp: reset))
        }
        guard !meters.isEmpty else { throw UsageError.unavailable }
        return UsageReport(meters: meters)
    }

    private struct CreditReport: Decodable {
        struct Payload: Decodable { let remaining_credits: Decimal }
        struct Command: Decodable { let data: Payload }
        let command: Command
    }

    private struct Report: Decodable {
        struct Bucket: Decodable {
            let id: String
            let window: String
            let disabled: Bool?
            let remaining_fraction: Double?
            let reset_time: String?

            var meterWindow: UsageMeter.Window? {
                window == "5h" ? .fiveHour : UsageMeter.Window(period: window)
            }
        }
        struct Group: Decodable { let buckets: [Bucket] }
        struct Payload: Decodable { let groups: [Group] }
        struct Command: Decodable { let data: Payload }
        let command: Command
    }
}
