import Foundation

public struct ClaudeCodeUsage: UsageSource {
    private let install: ClaudeCodeInstall
    private let now: @Sendable () -> Date

    public init(install: ClaudeCodeInstall, now: @escaping @Sendable () -> Date = { .now }) {
        self.install = install
        self.now = now
    }

    public func report() async throws -> UsageReport {
        guard let limits = install.limits() else {
            throw install.connection == .connected ? UsageError.noRecentData : UsageError.notConnected
        }
        guard let report = UsageReport(meters: limits.meters).current(at: now()) else { throw UsageError.noRecentData }
        return report
    }
}
