import Foundation
import SubbarCore
@testable import SubbarState

struct NoSecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

final class Box<Value>: Sendable {
    private let lock = NSLock()
    nonisolated(unsafe) private var value: Value

    init(_ value: Value) {
        self.value = value
    }

    func withValue<Result>(_ body: (inout Value) throws -> Result) rethrows -> Result {
        lock.lock()
        defer { lock.unlock() }
        return try body(&value)
    }
}

final class Counts: Sendable {
    private let values = Box<[String: Int]>([:])

    func add(_ name: String) -> Int {
        values.withValue {
            $0[name, default: 0] += 1
            return $0[name]!
        }
    }

    subscript(name: String) -> Int { values.withValue { $0[name] ?? 0 } }
}

final class FakeFile: SubscriptionRepository {
    private let state: Box<(items: [Subscription], error: CocoaError?)>

    init(_ items: [Subscription] = [], error: CocoaError? = nil) {
        state = Box((items, error))
    }

    var items: [Subscription] { state.withValue { $0.items } }
    func repair() { state.withValue { $0.error = nil } }

    func load() throws -> [Subscription] {
        try state.withValue {
            if let error = $0.error { throw error }
            return $0.items
        }
    }

    func save(_ subscriptions: [Subscription]) throws { state.withValue { $0.items = subscriptions } }
}

struct FakeShop: AppCatalog {
    let counts = Counts()
    var failures = 0

    func search(_ term: String) async throws -> [AppListing] { [] }

    func listings(for ids: Set<Int>) async throws -> [AppListing] {
        if counts.add("lookup") <= failures { throw URLError(.timedOut) }
        return ids.map { AppListing(id: $0, title: "A", seller: "", artwork: URL(string: "https://x.test/\($0)")!) }
    }

    func artwork(at url: URL) async throws -> Data { Data() }
}

struct FakeImage: IconImage {
    let tint: IconTint?

    init() { tint = nil }

    init?(data: Data) { tint = nil }

    private init(tint: IconTint) { self.tint = tint }

    func tinted(_ tint: IconTint) -> FakeImage? { FakeImage(tint: tint) }
}

func plan(_ name: String = "A", currency: String = "USD", appID: Int? = nil, usage: UsageProvider? = nil) -> Subscription {
    Subscription(
        name: name, price: 5, currency: currency, cycle: .monthly,
        firstCharge: CalendarDay(year: 2026, month: 1, day: 5), appID: appID, usage: usage)
}

let testDay = CalendarDay(year: 2026, month: 12, day: 24)
let stockThemes = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Resources/Themes").standardizedFileURL

func scratchDefaults() -> UserDefaults { UserDefaults(suiteName: "subbar.tests.\(UUID().uuidString)")! }
func scratchFolder() -> URL { .temporaryDirectory.appending(path: UUID().uuidString) }
