import Foundation

struct AntigravityUsage: UsageSource {
    let account: UsageAccount

    func report() async throws -> UsageReport {
        let result = try await account.tool().run(
            ["usage", "--json"], environment: ["AGY_CLI_DISABLE_AUTO_UPDATE": "true"])
        guard result.status == 0 else { throw UsageError.notSignedIn(.gemini) }
        return try Self.report(from: result.output)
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
