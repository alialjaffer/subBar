import Foundation
import Testing
@testable import SubbarCore
@testable import SubbarState

@MainActor
@Suite struct DetectedAccountsTests {
    private struct Refused: LocalizedError { var errorDescription: String? { "Refused" } }

    private func accounts(
        _ store: SubscriptionStore, home: URL = scratchFolder(), tools: Set<UsageProvider> = [.gemini, .openCodeGo],
        signIns: [SignIn] = [], connect: @escaping (String?) throws -> Void = { _ in }
    ) -> DetectedAccounts {
        DetectedAccounts(
            store: store, currency: "USD",
            search: AccountSearch(
                home: home, hasTool: { tools.contains($0.provider) }, signIns: { _ in signIns }, check: { _ in }),
            connect: connect)
    }

    private func folder(_ names: [String]) throws -> URL {
        let home = scratchFolder()
        for name in names {
            let folder = home.appending(path: name)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data("{}".utf8).write(to: folder.appending(path: ".claude.json"))
        }
        return home
    }

    @Test func addsEveryChosenAccountWithoutAPrice() async {
        let store = SubscriptionStore(repository: FakeFile(), secrets: NoSecrets())
        let signIns = [SignIn(id: "1", label: "Work"), SignIn(id: "2", label: "Personal")]
        let detected = accounts(store, signIns: signIns)
        await detected.start()
        #expect(detected.selectedCount == 3)
        #expect(detected.addSelected(on: testDay))
        #expect(store.subscriptions.map(\.badge) == [nil, "WRK", "PRS"])
        #expect(store.subscriptions.allSatisfy { !$0.hasCharges && $0.category == .ai })
    }

    @Test func trackedAccountsCannotBeAddedAgain() async throws {
        let store = SubscriptionStore(repository: FakeFile([plan("Gemini", usage: .gemini)]), secrets: NoSecrets())
        let detected = accounts(store, tools: [.gemini])
        await detected.start()
        let row = try #require(detected.rows?.first)
        #expect(row.note == "Added")
        detected.toggle(row.id)
        #expect(detected.selectedCount == 0)
    }

    @Test func limitsJoinTheOneMatchingPlan() async {
        let store = SubscriptionStore(repository: FakeFile([plan("Google AI Pro"), plan("Netflix")]), secrets: NoSecrets())
        let detected = accounts(store, tools: [.gemini])
        await detected.start()
        #expect(detected.addSelected(on: testDay))
        #expect(store.subscriptions.map(\.usage) == [.gemini, nil])
        #expect(store.subscriptions[0].price == 5)
        #expect(store.subscriptions[0].hasCharges)
    }

    @Test func severalAccountsNeverGuessThePlan() async {
        let store = SubscriptionStore(repository: FakeFile([plan("OpenCode Go")]), secrets: NoSecrets())
        let detected = accounts(
            store, tools: [.openCodeGo], signIns: [SignIn(id: "1", label: "Work"), SignIn(id: "2", label: "Personal")])
        await detected.start()
        #expect(detected.addSelected(on: testDay))
        #expect(store.subscriptions.map(\.usage) == [nil, .openCodeGo, .openCodeGo])
    }

    @Test func claudeIsConnectedWhenItIsAdded() async throws {
        let store = SubscriptionStore(repository: FakeFile(), secrets: NoSecrets())
        var connected: [String?] = []
        let home = try folder([".claude-subbar-one", ".claude-subbar-two"])
        let detected = accounts(store, home: home, tools: []) { connected.append($0) }
        await detected.start()
        #expect(detected.rows?.count == 2)
        detected.toggle(try #require(detected.rows?.first).id)
        #expect(connected.isEmpty)
        #expect(detected.addSelected(on: testDay))
        #expect(connected.count == 1)
        #expect(connected.first??.hasSuffix(".claude-subbar-two") == true)
        #expect(store.subscriptions.count == 1)
    }

    @Test func anAccountThatCannotConnectIsNotAdded() async throws {
        let store = SubscriptionStore(repository: FakeFile(), secrets: NoSecrets())
        let home = try folder([".claude-subbar-one"])
        let detected = accounts(store, home: home, tools: [.gemini]) { _ in throw Refused() }
        await detected.start()
        #expect(!detected.addSelected(on: testDay))
        #expect(detected.message == "Refused")
        #expect(store.subscriptions.map(\.usage) == [.gemini])
    }
}
