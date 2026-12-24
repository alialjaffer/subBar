import Foundation

public struct SourceCheckout: Sendable {
    public enum Status: Equatable, Sendable {
        case current
        case available(changes: [String])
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
        guard try await git("fetch", "--quiet").status == 0 else { throw UpdateError.checkFailed }
        let log = try await git("log", "--format=%s", "\(builtCommit)..@{upstream}")
        guard log.status == 0 else { throw UpdateError.checkFailed }
        let changes = String(decoding: log.output, as: UTF8.self).split(whereSeparator: \.isNewline).map(String.init)
        return changes.isEmpty ? .current : .available(changes: changes)
    }

    public func install() async throws {
        guard try await git("merge", "--ff-only", "--quiet", "@{upstream}").status == 0 else {
            throw UpdateError.sourceChanged(folder)
        }
        let build = try await tool("/usr/bin/make").run(["-C", folder, "app"], timeLimit: Self.buildTimeLimit)
        guard build.status == 0 else { throw UpdateError.buildFailed(folder) }
        let swap = try await tool("/bin/bash").run([folder + "/scripts/install-app.sh"])
        guard swap.status == 0 else { throw UpdateError.installFailed(folder) }
    }

    private func git(_ arguments: String...) async throws -> CommandLineTool.Result {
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
