import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class UsageMonitor {
    enum Reading: Equatable {
        case meters([UsageMeter])
        case problem(String)
    }

    private(set) var readings: [UsageAccount: Reading] = [:]

    private static let refreshInterval = Duration.seconds(300)
    private static let minimumGap: TimeInterval = 30

    private let source: (UsageAccount) -> any UsageSource
    private var lastRefresh: [UsageAccount: Date] = [:]

    public init(source: @escaping (UsageAccount) -> any UsageSource = \.source) {
        self.source = source
    }

    func keepFresh(_ accounts: Set<UsageAccount>) async {
        readings = readings.filter { accounts.contains($0.key) }
        while !accounts.isEmpty, !Task.isCancelled {
            await refresh(accounts)
            try? await Task.sleep(for: Self.refreshInterval)
        }
    }

    func refresh(_ accounts: Set<UsageAccount>, force: Bool = false) async {
        let now = Date.now
        let due = accounts.filter {
            force || now.timeIntervalSince(lastRefresh[$0] ?? .distantPast) >= Self.minimumGap
        }
        await withTaskGroup(of: (UsageAccount, Reading).self) { group in
            for account in due {
                let source = source(account)
                lastRefresh[account] = now
                group.addTask { (account, await Self.read(source)) }
            }
            for await (account, reading) in group {
                readings[account] = reading
            }
        }
    }

    private nonisolated static func read(_ source: any UsageSource) async -> Reading {
        do {
            return .meters(try await source.meters())
        } catch {
            return .problem(((error as? UsageError) ?? .unavailable).localizedDescription)
        }
    }
}
