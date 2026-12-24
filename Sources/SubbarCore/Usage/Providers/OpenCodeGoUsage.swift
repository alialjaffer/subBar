import Foundation

struct OpenCodeGoUsage: UsageSource {
    private static let endpoint = URL(string: "https://opencode.ai/inference/go/v1/usage")!

    let account: UsageAccount

    func report() async throws -> UsageReport {
        let export = try await account.tool().run(["auth", "export", "opencode-go"])
        guard export.status == 0 else { throw UsageError.notSignedIn(.openCodeGo) }
        return try await firstAccepted(of: Self.keys(from: export.output))
    }

    func firstAccepted(of keys: [String]) async throws -> UsageReport {
        var rejection = UsageError.notSignedIn(.openCodeGo)
        for key in keys {
            do {
                let request = APIRequest(provider: .openCodeGo, key: key)
                return try Self.report(from: await request.get(Self.endpoint))
            } catch let error as UsageError where error != .unavailable {
                rejection = error
            }
        }
        throw rejection
    }

    static func keys(from export: Data) throws -> [String] {
        let credentials = try JSONDecoder().decode([Credential].self, from: export)
        let active = credentials.filter { $0.active == true }
        let inactive = credentials.filter { $0.active != true }
        return (active + inactive).compactMap(\.value.key)
    }

    static func report(from data: Data) throws -> UsageReport {
        let usage = try JSONDecoder().decode(Response.self, from: data).usage
        let meters = try [
            (UsageMeter.Window.fiveHour, usage.rolling),
            (.weekly, usage.weekly),
            (.monthly, usage.monthly),
        ].map { window, meter in
            UsageMeter(
                window: window, percent: meter.percent, resetsAt: try Date(isoTimestamp: meter.resetsAt))
        }
        return UsageReport(meters: meters)
    }

    private struct Credential: Decodable {
        struct Value: Decodable { let key: String? }
        let active: Bool?
        let value: Value
    }

    private struct Response: Decodable {
        struct Meter: Decodable {
            let percent: Double
            let resetsAt: String
        }
        struct Usage: Decodable {
            let rolling, weekly, monthly: Meter
        }
        let usage: Usage
    }
}
