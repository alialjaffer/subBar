import Testing
@testable import SubbarCore

private actor Load {
    private var now = 0
    private(set) var most = 0

    func start() {
        now += 1
        most = max(most, now)
    }

    func end() { now -= 1 }
}

@Suite struct ConcurrentWorkTests {
    @Test func everyResultArrivesWithinTheLimit() async {
        let load = Load()
        var results: [Int] = []
        for await value in (0..<20).results(limit: 3, of: { number in
            await load.start()
            try? await Task.sleep(for: .milliseconds(3))
            await load.end()
            return number
        }) {
            results.append(value)
        }
        #expect(results.sorted() == Array(0..<20))
        #expect(await load.most <= 3)
    }

    @MainActor
    @Test func resultsAreHandledWhereTheyWereAskedFor() async {
        var count = 0
        for await _ in (0..<50).results(limit: 4, of: { $0 }) {
            MainActor.assertIsolated()
            count += 1
        }
        #expect(count == 50)
    }

    @Test func nothingToDoEndsAtOnce() async {
        for await _ in [Int]().results(limit: 4, of: { $0 }) { Issue.record("There was nothing to do") }
    }
}
