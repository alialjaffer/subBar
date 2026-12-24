import Foundation

public struct RetryPolicy: Sendable {
    public static let request = RetryPolicy(attempts: 3, base: .milliseconds(500), cap: .seconds(8))
    public static let background = RetryPolicy(attempts: 6, base: .seconds(60), cap: .seconds(3600))

    let attempts: Int
    let base: Duration
    let cap: Duration

    public init(attempts: Int, base: Duration, cap: Duration) {
        self.attempts = attempts
        self.base = base
        self.cap = cap
    }

    public func delay(after failures: Int, random: Double = .random(in: 0...1)) -> Duration {
        let doubled = base * (1 << min(max(failures - 1, 0), 16))
        return min(doubled, cap) * (0.5 + 0.5 * random)
    }

    public func run(
        isolation: isolated (any Actor)? = #isolation, until work: () async -> Bool
    ) async {
        for attempt in 1...attempts {
            if await work() || attempt == attempts { return }
            guard (try? await Task.sleep(for: delay(after: attempt))) != nil else { return }
        }
    }
}
