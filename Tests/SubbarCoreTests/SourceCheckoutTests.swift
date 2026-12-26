import Foundation
import Testing
@testable import SubbarCore

@Suite(.serialized) final class SourceCheckoutTests {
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
            printf '# Changelog\\n\\n## v0.1.0\\n\\n- One.\\n' > CHANGELOG.md
            git add -A && git commit -qm First && git tag v0.1.0 && git push -q origin HEAD:main v0.1.0
            cd .. && git clone -q remote.git clone
            """)
        return SourceCheckout(folder: clone, builtCommit: try await shell("git -C clone rev-parse HEAD"))
    }

    private func publish(release: Bool = true) async throws {
        try await shell("""
            cd author
            echo two > version
            printf '# Changelog\\n\\n## v0.2.0\\n\\n- Two things. With details.\\n\\n## v0.1.0\\n\\n- One.\\n' > CHANGELOG.md
            git commit -qam 'Second change'
            \(release ? "git tag v0.2.0" : "true")
            git push -q origin HEAD:main --tags
            """)
    }

    @Test func anSSHRemoteOnGitHubIsReadWithoutSigningIn() {
        func rewrite(_ remote: String) -> String? { SourceCheckout.anonymousOptions(for: remote)?[1] }
        #expect(rewrite("git@github.com:me/app.git") == "url.https://github.com/.insteadOf=git@github.com:")
        #expect(rewrite("git@GitHub.com:me/app.git") == "url.https://github.com/.insteadOf=git@GitHub.com:")
        #expect(rewrite("ssh://git@github.com/me/app") == "url.https://github.com/.insteadOf=ssh://git@github.com/")
        for other in ["https://github.com/me/app", "git@gitlab.com:me/app.git", "/tmp/app.git"] {
            #expect(rewrite(other) == nil)
        }
    }

    @Test func aPrivateRepositoryIsStillReadOverSSH() async throws {
        let checkout = try await prepare(build: "true")
        try await publish()
        try await shell("""
            printf '#!/bin/bash\\necho used >> "%s/ssh-log"\\nexec git upload-pack "%s/remote.git"\\n' "$PWD" "$PWD" > ssh
            chmod +x ssh
            git -C clone remote set-url origin git@github.com:me/private.git
            git -C clone config core.sshCommand "'$PWD/ssh'"
            git -C clone config http.proxy http://127.0.0.1:1
            """)
        #expect(try await checkout.status() == .available(version: "v0.2.0", changes: ["Two things."]))
        #expect(try await shell("sort -u ssh-log") == "used")
    }

    @Test func workThatIsNotReleasedIsNotOffered() async throws {
        let checkout = try await prepare(build: "cp version built")
        try await publish(release: false)
        #expect(try await checkout.status() == .current)
        try await shell("cd author && git tag v0.2.0 && echo three > version && git commit -qam Third && git push -q origin HEAD:main --tags")
        #expect(try await checkout.status() == .available(version: "v0.2.0", changes: ["Two things."]))
        try await checkout.install()
        #expect(try await shell("cat clone/installed") == "two")
    }

    @Test func aBuildNewerThanTheReleaseIsCurrent() async throws {
        let checkout = try await prepare(build: "true")
        try await publish()
        try await shell("cd author && echo three > version && git commit -qam Third && git push -q origin HEAD:main && cd ../clone && git pull -q")
        let newer = SourceCheckout(folder: checkout.folder, builtCommit: try await shell("git -C clone rev-parse HEAD"))
        #expect(try await newer.status() == .current)
    }

    @Test func aReleaseWithoutAChangelogShowsItsCommits() async throws {
        let checkout = try await prepare(build: "true")
        try await publish()
        try await shell("cd author && git rm -q CHANGELOG.md && git commit -qm 'Third change' && git tag v0.3.0 && git push -q origin HEAD:main --tags")
        #expect(try await checkout.status() == .available(version: "v0.3.0", changes: ["Third change", "Second change"]))
    }

    @Test func findsBuildsAndInstallsNewCommits() async throws {
        let checkout = try await prepare(build: "cp version built")
        #expect(try await checkout.status() == .current)
        try await publish()
        #expect(try await checkout.status() == .available(version: "v0.2.0", changes: ["Two things."]))
        try await checkout.install()
        #expect(try await shell("cat clone/installed") == "two")
    }

    @Test func aFailedBuildInstallsNothingAndCanBeRetried() async throws {
        let checkout = try await prepare(build: "false")
        try await publish()
        #expect(try await checkout.status() == .available(version: "v0.2.0", changes: ["Two things."]))
        await #expect(throws: UpdateError.buildFailed(clone)) { try await checkout.install() }
        #expect(!FileManager.default.fileExists(atPath: clone + "/installed"))
        #expect(try await checkout.status() == .available(version: "v0.2.0", changes: ["Two things."]))
    }

    @Test func localChangesAreNeverOverwritten() async throws {
        let checkout = try await prepare(build: "true")
        try await publish()
        try await shell("echo mine > clone/version")
        #expect(try await checkout.status() == .available(version: "v0.2.0", changes: ["Two things."]))
        await #expect(throws: UpdateError.sourceChanged(clone)) { try await checkout.install() }
        #expect(try await shell("cat clone/version") == "mine")
    }

    @Test func theChangelogStopsAtTheInstalledVersion() {
        let text = "# Changelog\n\n## Unreleased\n\n- Later.\n\n## v3\n\n### Added\n\n- **Bold** move. More.\n- Plain\n\n## v2\n\n- Two.\n\n## v1\n\n- One.\n"
        #expect(Changelog.changes(in: text, after: "v1") == ["Bold move.", "Plain", "Two."])
        #expect(Changelog.changes(in: text, after: nil) == ["Bold move.", "Plain"])
        #expect(Changelog.changes(in: text, after: "v3").isEmpty)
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
