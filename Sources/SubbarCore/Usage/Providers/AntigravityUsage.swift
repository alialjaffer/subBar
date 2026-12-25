import Foundation

struct AntigravityUsage: UsageSource {
    let account: UsageAccount

    func report() async throws -> UsageReport {
        let tool = try account.tool()
        let usage = try await tool.run(["usage", "--json"], environment: Self.environment)
        guard usage.status == 0 else { throw UsageError.notSignedIn(.gemini) }
        let limits = try Self.groups(from: usage.output)
        let credits = try? await tool.run(
            ["-p", "/credits", "--output-format", "json"], environment: Self.environment)
        return UsageReport(groups: limits, credits: credits.flatMap { Self.credits(from: $0.output) })
    }

    private static let environment = ["AGY_CLI_DISABLE_AUTO_UPDATE": "true"]

    static func credits(from data: Data) -> UsageReport.Credits? {
        guard let amount = try? JSONDecoder().decode(CreditReport.self, from: data).command.data.remaining_credits,
              amount > 0
        else { return nil }
        return .init(amount: amount, coversLimits: false)
    }

    static func groups(from data: Data) throws -> [LimitGroup] {
        let groups = try JSONDecoder().decode(Report.self, from: data).command.data.groups.compactMap { group in
            let meters = try group.buckets.compactMap { try $0.meter }
            guard let id = group.buckets.first?.id.split(separator: "-").first, !meters.isEmpty else { return nil }
            return LimitGroup(id: String(id), name: group.shortName, meters: meters)
        } as [LimitGroup]
        guard !groups.isEmpty else { throw UsageError.unavailable }
        return groups.filter { $0.id == ownModels } + groups.filter { $0.id != ownModels }
    }

    private static let ownModels = "gemini"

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

            var meter: UsageMeter? {
                get throws {
                    guard disabled != true, let remaining = remaining_fraction, let reset = reset_time,
                          let window = window == "5h" ? .fiveHour : UsageMeter.Window(period: window)
                    else { return nil }
                    return UsageMeter(
                        window: window, percent: (1 - remaining) * 100, resetsAt: try Date(isoTimestamp: reset))
                }
            }
        }
        struct Group: Decodable {
            let name: String?
            let buckets: [Bucket]

            var shortName: String {
                (name ?? "Other").replacingOccurrences(of: " models", with: "", options: .caseInsensitive)
            }
        }
        struct Payload: Decodable { let groups: [Group] }
        struct Command: Decodable { let data: Payload }
        let command: Command
    }
}
