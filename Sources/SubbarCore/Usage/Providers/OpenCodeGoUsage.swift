import Foundation

struct OpenCodeGoUsage: UsageSource {
    private static let endpoint = URL(string: "https://opencode.ai/inference/go/v1/usage")!

    let account: UsageAccount
    var firstVersionFile = Self.standardFirstVersionFile

    private static var standardFirstVersionFile: URL {
        let folder = ProcessInfo.processInfo.environment["XDG_DATA_HOME"].flatMap { $0.isEmpty ? nil : $0 }
        let path = NSString(string: folder ?? "~/.local/share").expandingTildeInPath
        return URL(filePath: path).appending(path: "opencode/auth.json")
    }

    func report() async throws -> UsageReport {
        try await firstAccepted(of: Self.keys(from: credentials(), signIn: account.signIn))
    }

    func signIns() async throws -> [SignIn] {
        try await Self.signIns(from: credentials())
    }

    func credentials() async throws -> [Credential] {
        let export = try await account.tool().run(["auth", "export", "opencode-go"])
        if export.status == 0 { return try Self.credentials(fromExport: export.output) }
        guard let file = try? Data(contentsOf: firstVersionFile) else { throw UsageError.notSignedIn(.openCodeGo) }
        return try Self.credentials(fromFirstVersion: file)
    }

    static func credentials(fromExport data: Data) throws -> [Credential] {
        try JSONDecoder().decode([Credential].self, from: data)
    }

    static func credentials(fromFirstVersion data: Data) throws -> [Credential] {
        guard let value = try JSONDecoder().decode(FirstVersion.self, from: data).openCodeGo else { return [] }
        return [Credential(id: "opencode-go", label: "OpenCode Go", active: true, value: value)]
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

    static func signIns(from credentials: [Credential]) -> [SignIn] {
        SignIn.numbered(credentials.compactMap { credential in
            guard let id = credential.id, credential.value.key != nil else { return nil }
            return SignIn(id: id, label: credential.label ?? "Account", isActive: credential.active == true)
        })
    }

    static func keys(from credentials: [Credential], signIn: String? = nil) throws -> [String] {
        if let signIn {
            guard let key = credentials.first(where: { $0.id == signIn })?.value.key else {
                throw UsageError.accountMissing(.openCodeGo)
            }
            return [key]
        }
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

    struct Credential: Decodable {
        struct Value: Decodable { let key: String? }
        let id: String?
        let label: String?
        let active: Bool?
        let value: Value
    }

    private struct FirstVersion: Decodable {
        let openCodeGo: Credential.Value?

        enum CodingKeys: String, CodingKey { case openCodeGo = "opencode-go" }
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
