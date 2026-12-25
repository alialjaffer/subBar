import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class UsageMonitor {
    package enum Reading: Equatable {
        case report(UsageReport)
        case problem(String)
    }

    package private(set) var readings: [UsageAccount: Reading] = [:]

    private static let refreshInterval = Duration.seconds(300)
    private static let minimumGap: TimeInterval = 30
    private static let concurrentReads = 4

    private let source: (UsageAccount) -> any UsageSource
    @ObservationIgnored private var lastRefresh: [UsageAccount: Date] = [:]
    @ObservationIgnored private var newestRequest: [UsageAccount: Int] = [:]
    @ObservationIgnored private var requestCount = 0

    public init(source: @escaping (UsageAccount) -> any UsageSource) {
        self.source = source
    }

    package func groups(of account: UsageAccount) -> [LimitGroup]? {
        guard case .report(let report) = readings[account], report.groups.count > 1 else { return nil }
        return report.groups
    }

    package func keepFresh(_ accounts: Set<UsageAccount>) async {
        readings = readings.filter { accounts.contains($0.key) }
        newestRequest = newestRequest.filter { accounts.contains($0.key) }
        lastRefresh = lastRefresh.filter { accounts.contains($0.key) }
        while !accounts.isEmpty, !Task.isCancelled {
            await Task { await refresh(accounts) }.value
            try? await Task.sleep(for: Self.refreshInterval)
        }
    }

    package func refresh(_ accounts: Set<UsageAccount>, force: Bool = false) async {
        let now = Date.now
        let due = accounts.filter {
            force || now.timeIntervalSince(lastRefresh[$0] ?? .distantPast) >= Self.minimumGap
        }
        let requests = due.map { account in
            requestCount += 1
            newestRequest[account] = requestCount
            lastRefresh[account] = now
            return Request(account: account, number: requestCount, source: source(account))
        }
        let results = requests.results(limit: Self.concurrentReads) { request in
            (request, await Self.read(request.source))
        }
        for await (request, reading) in results where newestRequest[request.account] == request.number {
            readings[request.account] = reading
        }
    }

    private struct Request: Sendable {
        let account: UsageAccount
        let number: Int
        let source: any UsageSource
    }

    private nonisolated static func read(_ source: any UsageSource) async -> Reading {
        do {
            return .report(try await source.report())
        } catch {
            return .problem(((error as? UsageError) ?? .unavailable).localizedDescription)
        }
    }
}
