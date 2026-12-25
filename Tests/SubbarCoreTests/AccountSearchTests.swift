import Foundation
import Testing
@testable import SubbarCore

@Suite final class AccountSearchTests {
    private let home = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    deinit {
        try? FileManager.default.removeItem(at: home)
    }

    private func make(_ path: String) throws {
        let file = home.appending(path: path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: file)
    }

    private func search(
        tools: Set<UsageProvider> = [], signIns: [SignIn] = [], failures: [UsageProvider: UsageError] = [:]
    ) -> AccountSearch {
        AccountSearch(
            home: home, hasTool: { tools.contains($0.provider) }, signIns: { _ in signIns },
            check: { if let error = failures[$0.provider] { throw error } })
    }

    private func tracked(_ provider: UsageProvider, location: String? = nil, signIn: String? = nil) -> Set<UsageAccount> {
        [UsageAccount(provider: provider, location: location, signIn: signIn, subscriptionID: UUID())]
    }

    @Test func eachClaudeFolderIsAnAccount() async throws {
        try make(".claude/.claude.json")
        try make(".claude-work/.claude.json")
        try make(".config/claude-client/.credentials.json")
        try make(".claude-notes/readme.md")
        let found = await search().run()
        #expect(found.map(\.badge) == [nil, "WRK", "CLN"])
        #expect(found.map(\.name) == ["~/.claude", "~/.claude-work", "~/.config/claude-client"])
        #expect(found.map(\.account.location) == [nil, "~/.claude-work", "~/.config/claude-client"])
        #expect(found.allSatisfy { $0.provider == .claude })
    }

    @Test func codexNeedsItsToolAndNeverRunsWithoutAFolder() async throws {
        try make(".codex-work/auth.json")
        #expect(await search().run().isEmpty)
        let found = await search(tools: [.chatGPT]).run()
        #expect(found.map(\.status) == [.problem("Not signed in"), .ready])
        #expect(found.map(\.account.signIn) == [nil, "~/.codex-work"])
    }

    @Test func openCodeListsEverySignIn() async throws {
        let work = SignIn(id: "1", label: "Work", isActive: true), home = SignIn(id: "2", label: "Personal")
        let found = await search(tools: [.openCodeGo], signIns: [work, home]).run()
        #expect(found.map(\.account.signIn) == ["1", "2"])
        #expect(found.map(\.badge) == ["WRK", "PRS"])
        #expect(found.map { $0.isTracked(by: tracked(.openCodeGo)) } == [true, false])
        #expect(found.map { $0.isTracked(by: tracked(.openCodeGo, signIn: "2")) } == [false, true])
    }

    @Test func oneSignInNeedsNoName() async throws {
        let found = await search(tools: [.openCodeGo], signIns: [SignIn(id: "1", label: "Default")]).run()
        #expect(found.map(\.name) == [nil])
        #expect(found.map(\.account.signIn) == [nil])
        #expect(found[0].isTracked(by: tracked(.openCodeGo, signIn: "1")))
        #expect(found[0].isTracked(by: tracked(.openCodeGo)))
    }

    @Test func eachGrokFolderIsAnAccount() async throws {
        try make(".grok/auth.json")
        try make(".grok-work/auth.json")
        let found = await search(tools: [.grok]).run()
        #expect(found.map(\.account.signIn) == [nil, "~/.grok-work"])
        #expect(found.map(\.badge) == [nil, "WRK"])
        #expect(found.map { $0.isTracked(by: tracked(.grok, signIn: "~/.grok-work")) } == [false, true])
        try make("accounts/grok-shop/auth.json")
        let chosen = await search(tools: [.grok, .chatGPT]).look(in: home.appending(path: "accounts/grok-shop"))
        #expect(chosen?.provider == .grok)
    }

    @Test func problemsAreExplained() async throws {
        try make(".grok/auth.json")
        let found = await search(
            tools: [.gemini, .grok, .muse],
            failures: [.gemini: .notSignedIn(.gemini), .grok: .toolOutdated(.grok), .muse: .unavailable]).run()
        #expect(found.map(\.status) == [.problem("Needs an update"), .problem("Not signed in"), .ready])
    }

    @Test func trackedFoldersAreRecognizedHoweverTheyAreWritten() async throws {
        try make(".claude-work/.claude.json")
        let found = await search().run()[0]
        #expect(found.isTracked(by: tracked(.claude, location: "~/.claude-work")))
        #expect(found.isTracked(by: tracked(.claude, location: NSHomeDirectory() + "/.claude-work/")))
        #expect(!found.isTracked(by: tracked(.claude)))
        #expect(!found.isTracked(by: tracked(.gemini)))
    }

    @Test func grokAndCursorShareOneAccount() async throws {
        let found = await search(tools: [.grok]).run()
        #expect(found[0].isTracked(by: tracked(.cursor)))
    }

    @Test func aChosenFolderIsRecognizedByItsFiles() async throws {
        try make("accounts/shop/auth.json")
        try make("accounts/team/.claude.json")
        try make("accounts/other/readme.md")
        let search = search(tools: [.chatGPT])
        let shop = await search.look(in: home.appending(path: "accounts/shop"))
        #expect(shop?.provider == .chatGPT)
        #expect(shop?.badge == "SHP")
        #expect(await search.look(in: home.appending(path: "accounts/team"))?.provider == .claude)
        #expect(await search.look(in: home.appending(path: "accounts/other")) == nil)
    }

    @Test(arguments: [("work", "WRK"), ("team", "TEA"), ("me", "ME"), ("Personal", "PRS"), ("", "")])
    func badgesAreShort(name: String, badge: String) {
        #expect(FoundAccount.badge(for: name) == badge)
    }
}
