import Foundation

struct GrokUsage: UsageSource {
    let account: UsageAccount

    func report() async throws -> UsageReport {
        let tool = try account.tool()
        let environment = try account.signInEnvironment()
        guard try await tool.hasCommand("usage", environment: environment) else { throw UsageError.toolOutdated(account.provider) }
        let result = try await tool.run(["usage", "--json"], environment: environment)
        guard result.status == 0 else { throw UsageError.notSignedIn(account.provider) }
        return try Self.report(from: result.output, provider: account.provider)
    }

    static func report(from data: Data, provider: UsageProvider) throws -> UsageReport {
        let usage = try JSONDecoder().decode(Response.self, from: data)
        guard usage.status == "ok", usage.partialFailure == nil,
              let percent = usage.usedPercent,
              let window = usage.period.flatMap(UsageMeter.Window.init(period:))
        else { throw UsageError.noAllowance(provider) }
        return UsageReport(meters: [
            UsageMeter(window: window, percent: percent, resetsAt: try usage.resetsAt.map(Date.init(isoTimestamp:)))
        ])
    }

    private struct Response: Decodable {
        struct Failure: Decodable {
            init(from decoder: Decoder) {}
        }
        let status: String
        let period: String?
        let usedPercent: Double?
        let resetsAt: String?
        let partialFailure: Failure?
    }
}
