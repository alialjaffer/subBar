import Foundation

public enum UsageProvider: String, Codable, CaseIterable, Sendable {
    case claude, gemini, openCodeGo

    public var appID: Int {
        switch self {
        case .claude: 6_473_753_684
        case .gemini: 6_477_489_729
        case .openCodeGo: 6_788_226_734
        }
    }

    public var searchTerm: String {
        switch self {
        case .claude: "Claude by Anthropic"
        case .gemini: "Google Gemini"
        case .openCodeGo: "OpenCode"
        }
    }

    public static func matching(_ name: String) -> UsageProvider? {
        let name = name.lowercased()
        if name.contains("claude") { return .claude }
        if ["gemini", "antigravity", "google ai"].contains(where: name.contains) { return .gemini }
        if name.contains("opencode") { return .openCodeGo }
        return nil
    }
}

public struct UsageMeter: Hashable, Sendable {
    public enum Window: CaseIterable, Sendable {
        case fiveHour, weekly, monthly
    }

    public let window: Window
    public let percent: Double
    public let resetsAt: Date

    public var remainingPercent: Double {
        min(max(100 - percent, 0), 100)
    }

    public init(window: Window, percent: Double, resetsAt: Date) {
        self.window = window
        self.percent = percent
        self.resetsAt = resetsAt
    }
}

public protocol UsageSource: Sendable {
    func meters() async throws -> [UsageMeter]
}

public enum UsageError: LocalizedError, Equatable {
    case notSignedIn(UsageProvider)
    case toolMissing(UsageProvider)
    case keyRejected, notSubscribed, notConnected, noRecentData, unavailable

    public var errorDescription: String? {
        switch self {
        case .notSignedIn(.gemini): "Open agy in Terminal and check your sign-in"
        case .notSignedIn(.openCodeGo): "Sign in to OpenCode Go in OpenCode"
        case .notSignedIn(.claude): "Sign in to Claude Code"
        case .toolMissing(.gemini): "The Antigravity CLI was not found"
        case .toolMissing(.openCodeGo): "OpenCode was not found"
        case .toolMissing(.claude): "Claude Code was not found"
        case .keyRejected: "Your OpenCode Go key has expired or is not valid"
        case .notSubscribed: "This OpenCode key has no Go subscription"
        case .notConnected: "Click this subscription below to connect Claude Code"
        case .noRecentData: "Use Claude Code to update these limits"
        case .unavailable: "Limits are not available right now"
        }
    }
}
