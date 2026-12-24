import Foundation

public struct ClaudeCodeUsage: UsageSource {
    private let install: ClaudeCodeInstall
    private let now: @Sendable () -> Date

    public init(install: ClaudeCodeInstall, now: @escaping @Sendable () -> Date = { .now }) {
        self.install = install
        self.now = now
    }

    public func meters() async throws -> [UsageMeter] {
        guard let limits = install.limits() else {
            throw install.connection == .connected ? UsageError.noRecentData : UsageError.notConnected
        }
        let meters = limits.meters.filter { $0.resetsAt > now() }
        guard !meters.isEmpty else { throw UsageError.noRecentData }
        return meters
    }
}
