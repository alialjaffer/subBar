import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import SubbarCore

private final class Stub: URLProtocol, @unchecked Sendable {
    enum Reply: Sendable { case status(Int, [String: String] = [:]), failure(URLError.Code) }

    private static let state = Locked<[String: (replies: [Reply], calls: Int)]>([:])

    static func script(_ replies: [Reply]) -> URL {
        let host = "\(UUID().uuidString.lowercased()).test"
        state.withLock { $0[host] = (replies, 0) }
        return URL(string: "https://\(host)/")!
    }

    static func calls(to url: URL) -> Int { state.withLock { $0[url.host()!]!.calls } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!
        let reply = Self.state.withLock { state in
            let host = url.host()!
            let index = state[host]!.calls
            state[host]!.calls += 1
            return state[host]!.replies[min(index, state[host]!.replies.count - 1)]
        }
        switch reply {
        case .status(let status, let headers):
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data("ok".utf8))
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        }
    }
}

@Suite struct HTTPClientTests {
    private let client: HTTPClient = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [Stub.self]
        return HTTPClient(
            configuration: configuration, policy: RetryPolicy(attempts: 3, base: .milliseconds(1), cap: .milliseconds(4)))
    }()

    @Test func briefFailuresAreRetried() async throws {
        let url = Stub.script([.status(503), .failure(.networkConnectionLost), .status(200)])
        #expect(try await client.get(url).status == 200)
        #expect(Stub.calls(to: url) == 3)
    }

    @Test func retriesEnd() async throws {
        let busy = Stub.script([.status(500)])
        #expect(try await client.get(busy).status == 500)
        #expect(Stub.calls(to: busy) == 3)
        let lost = Stub.script([.failure(.timedOut)])
        await #expect(throws: URLError.self) { try await client.get(lost) }
        #expect(Stub.calls(to: lost) == 3)
    }

    @Test(arguments: [400, 401, 403, 404])
    func answersThatWillNotChangeAreNotRetried(status: Int) async throws {
        let url = Stub.script([.status(status)])
        #expect(try await client.get(url).status == status)
        #expect(Stub.calls(to: url) == 1)
    }

    @Test func beingOfflineIsNotRetried() async {
        let url = Stub.script([.failure(.notConnectedToInternet)])
        await #expect(throws: URLError.self) { try await client.get(url) }
        #expect(Stub.calls(to: url) == 1)
    }

    @Test func aLongRetryAfterIsRespectedByGivingUp() async throws {
        let url = Stub.script([.status(429, ["Retry-After": "600"]), .status(200)])
        #expect(try await client.get(url).status == 429)
        #expect(Stub.calls(to: url) == 1)
    }

    @Test func delaysGrowStayCappedAndVary() {
        let policy = RetryPolicy(attempts: 5, base: .seconds(1), cap: .seconds(8))
        #expect([1, 2, 3, 4, 50].map { policy.delay(after: $0, random: 1) } == [1, 2, 4, 8, 8].map { .seconds($0) })
        #expect(policy.delay(after: 3, random: 0) == .seconds(2))
    }

    @Test func workIsRepeatedUntilItSucceeds() async {
        var runs = 0
        await RetryPolicy(attempts: 5, base: .zero, cap: .zero).run { runs += 1; return runs == 3 }
        #expect(runs == 3)
        await RetryPolicy(attempts: 2, base: .zero, cap: .zero).run { runs += 1; return false }
        #expect(runs == 5)
    }
}
