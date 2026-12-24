import Foundation

public struct OpenCodeGoUsage: UsageSource {
    private static let endpoint = URL(string: "https://opencode.ai/inference/go/v1/usage")!

    static let toolName = "opencode"

    private let location: String
    private let session: URLSession

    public init(location: String? = nil, session: URLSession = URLSession(configuration: .ephemeral)) {
        self.location = location ?? CommandLineTool.defaultPath(of: Self.toolName)
        self.session = session
    }

    public func meters() async throws -> [UsageMeter] {
        guard let tool = CommandLineTool(at: location) else {
            throw UsageError.toolMissing(.openCodeGo)
        }
        let export = try await tool.run(["auth", "export", "opencode-go"])
        guard export.status == 0 else { throw UsageError.notSignedIn(.openCodeGo) }
        return try await firstAccepted(of: Self.keys(from: export.output))
    }

    func firstAccepted(of keys: [String]) async throws -> [UsageMeter] {
        var rejection = UsageError.notSignedIn(.openCodeGo)
        for key in keys {
            do {
                return try await meters(using: key)
            } catch let error as UsageError where error != .unavailable {
                rejection = error
            }
        }
        throw rejection
    }

    private func meters(using key: String) async throws -> [UsageMeter] {
        var request = URLRequest(url: Self.endpoint)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: return try Self.meters(from: data)
        case 401: throw UsageError.keyRejected
        case 403: throw UsageError.notSubscribed
        default: throw UsageError.unavailable
        }
    }

    static func keys(from export: Data) throws -> [String] {
        let credentials = try JSONDecoder().decode([Credential].self, from: export)
        let active = credentials.filter { $0.active == true }
        let inactive = credentials.filter { $0.active != true }
        return (active + inactive).compactMap(\.value.key)
    }

    static func meters(from data: Data) throws -> [UsageMeter] {
        let usage = try JSONDecoder().decode(Response.self, from: data).usage
        return try [
            (UsageMeter.Window.fiveHour, usage.rolling),
            (.weekly, usage.weekly),
            (.monthly, usage.monthly),
        ].map { window, meter in
            UsageMeter(
                window: window, percent: meter.percent, resetsAt: try Date(isoTimestamp: meter.resetsAt))
        }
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
