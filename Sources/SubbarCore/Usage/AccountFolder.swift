import Foundation

struct AccountFolder: Sendable {
    static let claude = AccountFolder(
        provider: .claude, name: "claude", standard: ClaudeCodeInstall.defaultLocation,
        contents: ["projects", ".claude.json", ".credentials.json"])
    static let codex = AccountFolder(
        provider: .chatGPT, name: "codex", standard: "~/.codex", contents: ["auth.json", "config.toml", "sessions"])

    static let grok = AccountFolder(
        provider: .grok, name: "grok", standard: "~/.grok", contents: ["auth.json", "config.toml", "sessions"])

    let provider: UsageProvider
    let name: String
    let standard: String
    let contents: [String]

    static func kind(of folder: URL) -> AccountFolder? {
        let kinds = [codex, grok, claude].filter { $0.isAccount(folder) }
        return kinds.first { folder.lastPathComponent.lowercased().contains($0.name) } ?? kinds.first
    }

    var isRunByATool: Bool { provider != .claude }

    func isAccount(_ folder: URL) -> Bool {
        contents.contains { FileManager.default.fileExists(atPath: folder.appending(path: $0).path) }
    }

    func all(in home: URL) -> [URL] {
        let main = home.appending(path: ".\(name)")
        let places = [(home, ".\(name)"), (home.appending(path: ".config"), name)]
        let others = places.flatMap { place, prefix in
            ((try? FileManager.default.contentsOfDirectory(atPath: place.path)) ?? [])
                .filter { $0.hasPrefix(prefix) }
                .sorted()
                .map { place.appending(path: $0) }
        }
        return [main] + others.filter { $0.path != main.path && isAccount($0) }
    }

    func label(of folder: URL) -> String {
        let words = folder.lastPathComponent.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let own = words.filter { $0.lowercased() != name }
        return (own.isEmpty ? words : own).joined(separator: " ")
    }
}
