import Foundation

public struct ClaudeCodeInstall: Sendable {
    public enum Connection: Equatable, Sendable {
        case connected, disconnected, otherStatusLine, unreadableSettings
    }

    public enum ConnectionError: LocalizedError {
        case otherStatusLine, unreadableSettings, helperMissing

        public var errorDescription: String? {
            switch self {
            case .otherStatusLine: "Claude Code already has a status line. Remove it from settings.json first."
            case .unreadableSettings: "The Claude Code settings.json file is not valid JSON."
            case .helperMissing: "subBar is damaged. Install it again."
            }
        }
    }

    public static let defaultLocation = "~/.claude"
    public static let helperName = "subbar-statusline"

    private let folder: URL
    private let support: URL

    public init(location: String?, support: URL = .subbarSupport) {
        let path = NSString(string: location ?? Self.defaultLocation).expandingTildeInPath
        folder = URL(filePath: path, directoryHint: .isDirectory).standardizedFileURL
        self.support = support
    }

    public var connection: Connection {
        guard let data = try? Data(contentsOf: settings) else { return .disconnected }
        guard let values = try? StrictJSON.decode(Settings.self, from: data) else {
            return .unreadableSettings
        }
        guard let statusLine = values.statusLine else { return .disconnected }
        return statusLine.command == command ? .connected : .otherStatusLine
    }

    public func connect(bundledHelper: URL) throws {
        switch connection {
        case .connected, .disconnected: break
        case .otherStatusLine: throw ConnectionError.otherStatusLine
        case .unreadableSettings: throw ConnectionError.unreadableSettings
        }
        guard FileManager.default.isExecutableFile(atPath: bundledHelper.path) else {
            throw ConnectionError.helperMissing
        }
        try Self.installHelper(from: bundledHelper, support: support)
        if connection == .disconnected { try addStatusLine() }
    }

    public static func updateInstalledHelper(from bundledHelper: URL, support: URL = .subbarSupport) throws {
        let installed = helper(in: support)
        guard FileManager.default.fileExists(atPath: installed.path),
              !FileManager.default.contentsEqual(atPath: installed.path, andPath: bundledHelper.path)
        else { return }
        try installHelper(from: bundledHelper, support: support)
    }

    public func record(_ statusLineInput: Data) throws -> String {
        guard let limits = try JSONDecoder().decode(StatusLineInput.self, from: statusLineInput).rate_limits,
              limits.five_hour != nil || limits.seven_day != nil
        else { return "" }
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        try JSONEncoder().encode(limits.filled(from: self.limits())).write(to: usageFile, options: .atomic)
        return limits.summary
    }

    func limits() -> ClaudeLimits? {
        guard let data = try? Data(contentsOf: usageFile) else { return nil }
        return try? JSONDecoder().decode(ClaudeLimits.self, from: data)
    }

    var command: String {
        [Self.helper(in: support).path, folder.path].map(Self.shellQuoted).joined(separator: " ")
    }

    private var settings: URL {
        folder.appending(path: "settings.json")
    }

    private var usageFile: URL {
        support.appending(path: "claude-usage-\(Digest.sha256(folder.path).prefix(8)).json")
    }

    private func addStatusLine() throws {
        let target = settings.resolvingSymlinksInPath()
        guard FileManager.default.fileExists(atPath: target.path) else {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data("{\n\(try statusLineEntry())\n}\n".utf8).write(to: target, options: .atomic)
            return
        }
        let original = try Data(contentsOf: target)
        let isEmpty = try JSONDecoder().decode([String: AnyValue].self, from: original).isEmpty
        guard var text = String(data: original, encoding: .utf8), let start = text.firstIndex(of: "{") else {
            throw ConnectionError.unreadableSettings
        }
        let entry = "\n" + (try statusLineEntry()) + (isEmpty ? "\n" : ",")
        text.insert(contentsOf: entry, at: text.index(after: start))
        guard (try? StrictJSON.decode(Settings.self, from: Data(text.utf8))) != nil else {
            throw ConnectionError.unreadableSettings
        }
        let permissions = try FileManager.default.attributesOfItem(atPath: target.path)[.posixPermissions]
        let backup = target.deletingLastPathComponent().appending(path: "settings.json.before-subbar")
        try original.write(to: backup, options: .atomic)
        try Data(text.utf8).write(to: target, options: .atomic)
        if let permissions {
            for file in [target, backup] {
                try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: file.path)
            }
        }
    }

    private func statusLineEntry() throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        let literal = String(decoding: try encoder.encode(command), as: UTF8.self)
        return """
              "statusLine": {
                "type": "command",
                "command": \(literal)
              }
            """
    }

    private static func helper(in support: URL) -> URL {
        support.appending(path: "bin/\(helperName)")
    }

    private static func installHelper(from source: URL, support: URL) throws {
        let target = helper(in: support)
        let folder = target.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let draft = folder.appending(path: UUID().uuidString)
        try FileManager.default.copyItem(at: source, to: draft)
        guard rename(draft.path, target.path) == 0 else {
            try? FileManager.default.removeItem(at: draft)
            throw CocoaError(.fileWriteUnknown)
        }
    }

    private static func shellQuoted(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private struct Settings: Decodable {
        struct StatusLine: Decodable { let command: String? }
        let statusLine: StatusLine?
    }

    private struct AnyValue: Decodable {
        init(from decoder: Decoder) {}
    }

    private struct StatusLineInput: Decodable {
        let rate_limits: ClaudeLimits?
    }
}

struct ClaudeLimits: Codable {
    struct Limit: Codable {
        let used_percentage: Double
        let resets_at: TimeInterval
    }

    let five_hour: Limit?
    let seven_day: Limit?

    var meters: [UsageMeter] {
        [(UsageMeter.Window.fiveHour, five_hour), (.weekly, seven_day)].compactMap { window, limit in
            limit.map {
                UsageMeter(
                    window: window, percent: $0.used_percentage,
                    resetsAt: Date(timeIntervalSince1970: $0.resets_at))
            }
        }
    }

    func filled(from earlier: ClaudeLimits?) -> ClaudeLimits {
        ClaudeLimits(
            five_hour: five_hour ?? earlier?.five_hour, seven_day: seven_day ?? earlier?.seven_day)
    }

    var summary: String {
        meters.map { meter in
            let name = meter.window == .fiveHour ? "5h" : "week"
            return "\(name) \(Int(meter.remainingPercent.rounded()))% left"
        }
        .joined(separator: "  ")
    }
}
