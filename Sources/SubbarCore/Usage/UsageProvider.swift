import Foundation

public enum UsageProvider: String, Codable, CaseIterable, Sendable {
    case chatGPT, claude, cursor, deepSeek, gemini, grok, muse, openCodeGo, openRouter

    public static func matching(_ name: String) -> UsageProvider? {
        let words = " " + name.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: " ") + " "
        return allCases.first { provider in
            provider.profile.keywords.contains { words.contains(" \($0) ") }
        }
    }
}

public struct ProviderProfile: Sendable {
    public enum Access: Equatable, Sendable {
        case tool(String)
        case folder(String)
        case apiKey
    }

    public enum SignIns: Equatable, Sendable {
        case one
        case listed
        case folders(variable: String, standard: String)
    }

    public let label: String
    public let service: String
    public var planName: String { String(label.prefix { $0 != "(" }).trimmingCharacters(in: .whitespaces) }
    public let keywords: [String]
    public let appID: Int?
    public let searchTerm: String?
    public let access: Access
    public var signIns = SignIns.one
    public let note: String?
    let source: @Sendable (UsageAccount, any SecretStore) -> any UsageSource
}
