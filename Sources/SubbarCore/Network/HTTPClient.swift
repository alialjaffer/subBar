import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct HTTPClient: Sendable {
    static let connectionsPerHost = 6
    static let shared = HTTPClient(configuration: .default)
    static let secret = HTTPClient(configuration: .ephemeral)

    private static let longestServerDelay: TimeInterval = 20
    private static let transientStatuses: Set<Int> = [408, 429, 500, 502, 503, 504]
    private static let transientErrors: Set<URLError.Code> = [
        .timedOut, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed,
    ]

    private let session: URLSession
    private let policy: RetryPolicy

    init(configuration: URLSessionConfiguration, policy: RetryPolicy = .request) {
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 30
        configuration.httpMaximumConnectionsPerHost = Self.connectionsPerHost
        session = URLSession(configuration: configuration)
        self.policy = policy
    }

    func get(_ url: URL, headers: [String: String] = [:]) async throws -> (data: Data, status: Int) {
        var request = URLRequest(url: url)
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        var failures = 0
        while true {
            let wait: Duration
            do {
                let (data, response) = try await session.data(for: request)
                let http = response as? HTTPURLResponse
                let status = http?.statusCode ?? 0
                failures += 1
                guard Self.transientStatuses.contains(status), failures < policy.attempts,
                      let delay = delay(after: failures, response: http)
                else { return (data, status) }
                wait = delay
            } catch let error as URLError where Self.transientErrors.contains(error.code) {
                failures += 1
                guard failures < policy.attempts else { throw error }
                wait = policy.delay(after: failures)
            }
            try await Task.sleep(for: wait)
        }
    }

    private func delay(after failures: Int, response: HTTPURLResponse?) -> Duration? {
        let own = policy.delay(after: failures)
        guard let asked = response?.value(forHTTPHeaderField: "Retry-After").flatMap(TimeInterval.init) else { return own }
        return asked <= Self.longestServerDelay ? max(own, .seconds(asked)) : nil
    }
}
