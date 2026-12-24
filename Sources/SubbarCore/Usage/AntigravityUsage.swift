import Foundation

public struct AntigravityUsage: UsageSource {
    static let toolName = "agy"

    private let location: String

    public init(location: String? = nil) {
        self.location = location ?? CommandLineTool.defaultPath(of: Self.toolName)
    }

    public func meters() async throws -> [UsageMeter] {
        guard let tool = CommandLineTool(at: location) else { throw UsageError.toolMissing(.gemini) }
        let report = try await tool.run(["usage", "--json"], environment: ["AGY_CLI_DISABLE_AUTO_UPDATE": "true"])
        guard report.status == 0 else { throw UsageError.notSignedIn(.gemini) }
        return try Self.meters(from: report.output)
    }

    static func meters(from data: Data) throws -> [UsageMeter] {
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
        return meters
    }

    private struct Report: Decodable {
        struct Bucket: Decodable {
            let id: String
            let window: String
            let disabled: Bool?
            let remaining_fraction: Double?
            let reset_time: String?

            var meterWindow: UsageMeter.Window? {
                switch window {
                case "5h": .fiveHour
                case "weekly": .weekly
                case "monthly": .monthly
                default: nil
                }
            }
        }
        struct Group: Decodable { let buckets: [Bucket] }
        struct Payload: Decodable { let groups: [Group] }
        struct Command: Decodable { let data: Payload }
        let command: Command
    }
}
