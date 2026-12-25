import Foundation

public struct FoundAccount: Identifiable, Hashable, Sendable {
    public enum Status: Hashable, Sendable {
        case ready, needsConnection
        case problem(String)
    }

    public let account: UsageAccount
    public let name: String?
    public let badge: String?
    public var status: Status
    let identities: Set<String>

    public var id: String { identities.sorted().joined(separator: "|") }
    public var provider: UsageProvider { account.provider }

    public func isTracked(by accounts: Set<UsageAccount>) -> Bool {
        accounts.contains { identities.contains(Self.identity(of: $0)) }
    }

    static func identity(of account: UsageAccount) -> String {
        switch account.provider {
        case .claude: "claude " + path(account.location ?? ClaudeCodeInstall.defaultLocation)
        case .chatGPT: "codex " + path(account.signIn ?? AccountFolder.codex.standard)
        case .openCodeGo: "opencode " + (account.signIn ?? "active")
        case .cursor, .grok: "grok " + path(account.signIn ?? AccountFolder.grok.standard)
        case .deepSeek, .gemini, .muse, .openRouter:
            [account.provider.rawValue, account.keyID?.uuidString].compactMap { $0 }.joined(separator: " ")
        }
    }

    static func badge(for name: String) -> String {
        let letters = name.uppercased().filter(\.isLetter)
        guard let first = letters.first, letters.count > Subscription.badgeLimit else { return String(letters) }
        let consonants = letters.dropFirst().filter { !"AEIOUY".contains($0) }
        let short = String(first) + consonants.prefix(Subscription.badgeLimit - 1)
        return short.count == Subscription.badgeLimit ? short : String(letters.prefix(Subscription.badgeLimit))
    }

    private static func path(_ path: String) -> String {
        URL(filePath: NSString(string: path).expandingTildeInPath).resolvingSymlinksInPath().path
    }
}
