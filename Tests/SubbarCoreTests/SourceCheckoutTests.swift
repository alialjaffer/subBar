import Foundation
import Testing
@testable import SubbarCore

@Suite final class SourceCheckoutTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "subbar-" + UUID().uuidString)
    private var clone: String { root.path + "/clone" }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    @discardableResult
    private func shell(_ script: String) async throws -> String {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let tool = try #require(CommandLineTool(at: "/bin/bash"))
        let result = try await tool.run(["-ec", "cd '\(root.path)'\n" + script])
        #expect(result.status == 0)
        return String(decoding: result.output, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func prepare(build: String) async throws -> SourceCheckout {
        try await shell("""
            git init -q --bare -b main remote.git
            git clone -q remote.git author 2>/dev/null
            cd author
            git config user.name Test
            git config user.email test@example.com
            mkdir scripts
            printf 'app:\\n\\t\(build)\\n' > Makefile
            echo 'cp "$(dirname "$0")/../built" "$(dirname "$0")/../installed"' > scripts/install-app.sh
            echo one > version
            git add -A && git commit -qm First && git push -q origin HEAD:main
            cd .. && git clone -q remote.git clone
            """)
        return SourceCheckout(folder: clone, builtCommit: try await shell("git -C clone rev-parse HEAD"))
    }

    private func publish() async throws {
        try await shell("cd author && echo two > version && git commit -qam 'Second change' && git push -q origin HEAD:main")
    }

    @Test func findsBuildsAndInstallsNewCommits() async throws {
        let checkout = try await prepare(build: "cp version built")
        #expect(try await checkout.status() == .current)
        try await publish()
        #expect(try await checkout.status() == .available(changes: ["Second change"]))
        try await checkout.install()
        #expect(try await shell("cat clone/installed") == "two")
    }

    @Test func aFailedBuildInstallsNothingAndCanBeRetried() async throws {
        let checkout = try await prepare(build: "false")
        try await publish()
        #expect(try await checkout.status() == .available(changes: ["Second change"]))
        await #expect(throws: UpdateError.buildFailed(clone)) { try await checkout.install() }
        #expect(!FileManager.default.fileExists(atPath: clone + "/installed"))
        #expect(try await checkout.status() == .available(changes: ["Second change"]))
    }

    @Test func localChangesAreNeverOverwritten() async throws {
        let checkout = try await prepare(build: "true")
        try await publish()
        try await shell("echo mine > clone/version")
        #expect(try await checkout.status() == .available(changes: ["Second change"]))
        await #expect(throws: UpdateError.sourceChanged(clone)) { try await checkout.install() }
        #expect(try await shell("cat clone/version") == "mine")
    }

    @Test func explainsWhenThereIsNothingToCheck() async throws {
        let checkout = try await prepare(build: "true")
        try await shell("git -C clone remote remove origin")
        #expect(try await checkout.status() == .noRemote)
        await #expect(throws: UpdateError.sourceMissing("/missing")) {
            try await SourceCheckout(folder: "/missing", builtCommit: "abc").status()
        }
        #expect(SourceCheckout(info: [:]) == nil)
    }
}
