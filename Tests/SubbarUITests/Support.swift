import Foundation
import os
import SubbarCore
@testable import SubbarUI

struct NoSecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

final class Counts: Sendable {
    private let values = OSAllocatedUnfairLock<[String: Int]>(initialState: [:])
    func add(_ name: String) -> Int { values.withLock { $0[name, default: 0] += 1; return $0[name]! } }
    subscript(name: String) -> Int { values.withLock { $0[name] ?? 0 } }
}

final class FakeFile: SubscriptionRepository {
    private let state: OSAllocatedUnfairLock<(items: [Subscription], error: CocoaError?)>

    init(_ items: [Subscription] = [], error: CocoaError? = nil) {
        state = OSAllocatedUnfairLock(initialState: (items, error))
    }

    var items: [Subscription] { state.withLock { $0.items } }
    func repair() { state.withLock { $0.error = nil } }

    func load() throws -> [Subscription] {
        try state.withLock {
            if let error = $0.error { throw error }
            return $0.items
        }
    }

    func save(_ subscriptions: [Subscription]) throws { state.withLock { $0.items = subscriptions } }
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

func plan(_ name: String = "A", currency: String = "USD", appID: Int? = nil, usage: UsageProvider? = nil) -> Subscription {
    Subscription(
        name: name, price: 5, currency: currency, cycle: .monthly,
        firstCharge: CalendarDay(year: 2026, month: 1, day: 5), appID: appID, usage: usage)
}

let testDay = CalendarDay(year: 2026, month: 12, day: 24)
let stockThemes = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Resources/Themes").standardizedFileURL

func scratchDefaults() -> UserDefaults { UserDefaults(suiteName: "subbar.tests.\(UUID().uuidString)")! }
func scratchFolder() -> URL { .temporaryDirectory.appending(path: UUID().uuidString) }
