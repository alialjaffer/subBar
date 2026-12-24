import Foundation

public enum UsageError: LocalizedError, Equatable {
    case toolMissing(UsageProvider)
    case toolOutdated(UsageProvider)
    case notSignedIn(UsageProvider)
    case noAllowance(UsageProvider)
    case keyMissing(UsageProvider)
    case keyRejected(UsageProvider)
    case notConnected, noRecentData, unavailable

    public var errorDescription: String? {
        switch self {
        case .toolMissing(let provider): "\(provider.profile.service) was not found"
        case .toolOutdated(let provider): "Update \(provider.profile.service) to see these limits"
        case .notSignedIn(let provider): "Check your sign-in in \(provider.profile.service)"
        case .noAllowance(let provider): "\(provider.profile.service) reports no limits for this plan"
        case .keyMissing(let provider): "Click here to add your \(provider.profile.service) API key"
        case .keyRejected(let provider): "Your \(provider.profile.service) key has expired or is not valid"
        case .notConnected: "Click here to connect Claude Code"
        case .noRecentData: "Use Claude Code to update these limits"
        case .unavailable: "Limits are not available right now"
        }
    }
}
