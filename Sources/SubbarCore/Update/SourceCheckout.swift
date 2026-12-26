import Foundation

public struct SourceCheckout: Sendable {
    public enum Status: Equatable, Sendable {
        case current
        case available(version: String, changes: [String])
        case noRemote
    }

    public static let folderKey = "SubbarSourceFolder"
    public static let commitKey = "SubbarSourceCommit"

    private static let buildTimeLimit: TimeInterval = 15 * 60

    let folder: String
    let builtCommit: String

    public init?(info: [String: Any]) {
        guard let folder = info[Self.folderKey] as? String, let commit = info[Self.commitKey] as? String,
              !folder.isEmpty, !commit.isEmpty
        else { return nil }
        self.init(folder: folder, builtCommit: commit)
    }

    init(folder: String, builtCommit: String) {
        self.folder = folder
        self.builtCommit = builtCommit
    }

    public func status() async throws -> Status {
        guard FileManager.default.fileExists(atPath: folder + "/.git") else { throw UpdateError.sourceMissing(folder) }
        guard try await git("rev-parse", "--abbrev-ref", "@{upstream}").status == 0 else { return .noRemote }
        guard try await fetch() else { throw UpdateError.checkFailed }
        guard let release = try await release(before: "@{upstream}") else { return .current }
        switch try await git("merge-base", "--is-ancestor", release, builtCommit).status {
        case 0: return .current
        case 1: return .available(version: release, changes: try await changes(in: release))
        default: throw UpdateError.checkFailed
        }
    }

    public func install() async throws {
        guard let release = try await release(before: "@{upstream}") else { throw UpdateError.checkFailed }
        guard try await git("merge", "--ff-only", "--quiet", release).status == 0 else {
            throw UpdateError.sourceChanged(folder)
        }
        let build = try await tool("/usr/bin/make").run(["-C", folder, "app"], timeLimit: Self.buildTimeLimit)
        guard build.status == 0 else { throw UpdateError.buildFailed(folder) }
        let swap = try await tool("/bin/bash").run([folder + "/scripts/install-app.sh"])
        guard swap.status == 0 else { throw UpdateError.installFailed(folder) }
    }

    private func fetch() async throws -> Bool {
        let fetch = ["fetch", "--quiet", "--tags", "--force"]
        if let remote = try await lines(of: "remote", "get-url", "origin").first,
           let options = Self.anonymousOptions(for: remote),
           try await git(options + fetch).status == 0 {
            return true
        }
        return try await git(fetch).status == 0
    }

    static func anonymousOptions(for remote: String) -> [String]? {
        ["git@github.com:", "ssh://git@github.com/"]
            .first { remote.lowercased().hasPrefix($0) }
            .map { prefix in
                ["-c", "url.https://github.com/.insteadOf=\(remote.prefix(prefix.count))", "-c", "credential.helper="]
            }
    }

    private func release(before commit: String) async throws -> String? {
        try await lines(of: "describe", "--tags", "--abbrev=0", "--match", "v[0-9]*", commit).first
    }

    private func changes(in release: String) async throws -> [String] {
        let changelog = try await git("show", "\(release):CHANGELOG.md")
        let changes = changelog.status == 0
            ? Changelog.changes(
                in: String(decoding: changelog.output, as: UTF8.self), after: try await self.release(before: builtCommit))
            : []
        return changes.isEmpty
            ? try await lines(of: "log", "--no-merges", "--format=%s", "\(builtCommit)..\(release)") : changes
    }

    private func lines(of arguments: String...) async throws -> [String] {
        let result = try await git(arguments)
        guard result.status == 0 else { return [] }
        return String(decoding: result.output, as: UTF8.self).split(whereSeparator: \.isNewline).map(String.init)
    }

    private func git(_ arguments: String...) async throws -> CommandLineTool.Result {
        try await git(arguments)
    }

    private func git(_ arguments: [String]) async throws -> CommandLineTool.Result {
        try await tool("/usr/bin/git").run(["-C", folder] + arguments, environment: ["GIT_TERMINAL_PROMPT": "0"])
    }

    private func tool(_ path: String) throws -> CommandLineTool {
        guard let tool = CommandLineTool(at: path) else { throw UpdateError.checkFailed }
        return tool
    }
}

public enum UpdateError: LocalizedError, Equatable {
    case sourceMissing(String)
    case checkFailed
    case sourceChanged(String)
    case buildFailed(String)
    case installFailed(String)

    public var errorDescription: String? {
        switch self {
        case .sourceMissing(let folder):
            "subBar was built in \(folder), and that folder is gone. Clone the repository again and run make install."
        case .checkFailed:
            "subBar could not check for updates. Try again when you are online."
        case .sourceChanged(let folder):
            "The code in \(folder) has changes that the update would overwrite."
        case .buildFailed(let folder):
            "The new version did not build, so nothing changed. Run make app in \(folder) to see why."
        case .installFailed(let folder):
            "The new version could not be installed. Run make install in \(folder)."
        }
    }
}
