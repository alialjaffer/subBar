import Foundation
import Testing
@testable import SubbarCore

private struct MemorySecrets: SecretStore {
    var key: String?
    func read(_ id: UUID) throws -> String? { key }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

@Suite final class ProviderTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    private func account(_ provider: UsageProvider, script: String? = nil) throws -> UsageAccount {
        guard let script else {
            return UsageAccount(provider: provider, location: "/missing", subscriptionID: UUID())
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let tool = folder.appending(path: provider.rawValue)
        try ToolScript.write(script, to: tool)
        return UsageAccount(provider: provider, location: tool.path, subscriptionID: UUID())
    }

    private func report(_ provider: UsageProvider, script: String) async throws -> UsageReport {
        try await account(provider, script: script).source(secrets: MemorySecrets()).report()
    }

    private func data(_ json: String) -> Data { Data(json.utf8) }

    @Test func everyProviderExplainsWhatIsMissing() async throws {
        for provider in UsageProvider.allCases {
            let source = try account(provider).source(secrets: MemorySecrets())
            let expected: UsageError = switch provider.profile.access {
            case .tool: .toolMissing(provider)
            case .folder: .notConnected
            case .apiKey: .keyMissing(provider)
            }
            await #expect(throws: expected) { try await source.report() }
        }
    }

    @Test(arguments: [
        ("ChatGPT Plus", UsageProvider.chatGPT), ("Claude (Work)", .claude), ("Cursor Pro", .cursor),
        ("DeepSeek", .deepSeek), ("Google AI Pro", .gemini), ("SuperGrok", .grok), ("Muse Code", .muse),
        ("OpenCode Go", .openCodeGo), ("OpenRouter", .openRouter),
    ])
    func namesSuggestAProvider(name: String, provider: UsageProvider) {
        #expect(UsageProvider.matching(name) == provider)
    }

    @Test(arguments: ["Netflix", "Museum pass", "MuseScore"])
    func otherNamesSuggestNothing(name: String) {
        #expect(UsageProvider.matching(name) == nil)
    }

    @Test func codexHandshakeReadsLimits() async throws {
        let report = try await report(.chatGPT, script: """
            [[ "$1" == app-server ]] || exit 1
            read -r line; [[ "$line" == *'"initialize"'* ]] || exit 1
            echo '{"id":0,"result":{"userAgent":"x"}}'
            echo '{"method":"account/updated","params":{}}'
            read -r line; [[ "$line" == *'"initialized"'* ]] || exit 1
            read -r line; [[ "$line" == *'account/rateLimits/read'* ]] || exit 1
            echo '{"id":1,"result":{"rateLimits":{"limitId":"codex","primary":{"usedPercent":25,"windowDurationMins":300,"resetsAt":1730947200},"secondary":{"usedPercent":60,"windowDurationMins":10080,"resetsAt":null}}}}'
            sleep 30
            """)
        #expect(report.meters.map(\.window) == [.fiveHour, .weekly])
        #expect(report.meters.map(\.percent) == [25, 60])
        #expect(report.meters[0].resetsAt == Date(timeIntervalSince1970: 1_730_947_200))
    }

    @Test func codexThatExitsEarlyIsUnavailable() async throws {
        await #expect(throws: UsageError.unavailable) { try await self.report(.chatGPT, script: "exit 1") }
    }

    @Test func codexErrorMeansSignIn() {
        #expect(throws: UsageError.notSignedIn(.chatGPT)) {
            try CodexUsage.report(from: self.data(#"{"id":1,"error":{"code":-32600,"message":"no"}}"#))
        }
    }

    @Test func codexMonthlySpendingLimit() throws {
        let report = try CodexUsage.report(from: data("""
            {"id":1,"result":{"rateLimits":{"primary":null,"secondary":null,
            "individualLimit":{"unit":"usd","used":"5","limit":"20","remainingPercent":75,"resetsAt":1730947200}}}}
            """))
        #expect(report.meters.map(\.window) == [.monthly])
        #expect(report.meters.map(\.percent) == [25])
    }

    @Test(arguments: [
        (#"{"hasCredits":true,"unlimited":false,"balance":"640.25"}"#, UsageReport.Credits(amount: 640.25, coversLimits: true)),
        (#"{"hasCredits":true,"unlimited":true,"balance":null}"#, UsageReport.Credits(amount: nil, coversLimits: true)),
        (#"{"hasCredits":true,"unlimited":false,"balance":"0"}"#, nil),
        (#"{"hasCredits":false,"unlimited":false,"balance":"12"}"#, nil), ("null", nil),
    ])
    func codexCreditsShowOnlyWhenThereAreAny(json: String, credits: UsageReport.Credits?) throws {
        let report = try CodexUsage.report(from: data("""
            {"id":1,"result":{"rateLimits":{"primary":{"usedPercent":100,"windowDurationMins":300,"resetsAt":1730947200},
            "secondary":null,"credits":\(json)}}}
            """))
        #expect(report.credits == credits)
        let before = Date(timeIntervalSince1970: 1_730_940_000)
        #expect((report.blockingMeter(at: before) == nil) == (credits != nil))
        #expect(report.creditsInUse(at: before) == credits)
    }

    @Test func antigravityAsksForCreditsAfterTheLimits() async throws {
        let limits = #"{"command":{"data":{"groups":[{"buckets":[{"id":"gemini-5h","window":"5h","remaining_fraction":0,"reset_time":"2030-01-01T00:00:00Z"}]}]}}}"#
        func report(_ credits: String) async throws -> UsageReport {
            try await self.report(.gemini, script: """
                [[ "$1" == usage ]] && echo '\(limits)' && exit
                [[ "$*" == '-p /credits --output-format json' ]] && \(credits)
                """)
        }
        let some = try await report(#"echo '{"command":{"name":"credits","data":{"remaining_credits":1200}}}'"#)
        #expect(some.credits == .init(amount: 1200, coversLimits: false))
        #expect(some.blockingMeter(at: .now) != nil)
        #expect(try await report(#"echo '{"command":{"data":{"remaining_credits":0}}}'"#).credits == nil)
        let failed = try await report("exit 2")
        #expect(failed.credits == nil)
        #expect(failed.meters.count == 1)
    }

    private static let help = #"""
        if [[ "$1" == --help ]]; then printf 'Tool\n\nCommands:\n  login  Sign in\n  usage  Show usage\n'; exit; fi
        [[ "$*" == 'usage --json' ]] || exit 9

        """#

    @Test(arguments: [UsageProvider.grok, .cursor])
    func grokReportsItsPeriod(provider: UsageProvider) async throws {
        let report = try await report(provider, script: Self.help + """
            printf '{\n"status":"ok","plan":"Super","period":"weekly","usedPercent":68.31,\n"resetsAt":"2026-12-08T01:56:22Z","partialFailure":null}'
            """)
        #expect(report.meters.map(\.window) == [.weekly])
        #expect(report.meters.map(\.percent) == [68.31])
    }

    @Test(arguments: [
        #"{"status":"modelEndpoint"}"#,
        #"{"status":"ok","period":"weekly","usedPercent":12.5,"partialFailure":"stale"}"#,
    ])
    func grokWithoutAUsableLimit(json: String) {
        #expect(throws: UsageError.noAllowance(.grok)) {
            try GrokUsage.report(from: self.data(json), provider: .grok)
        }
    }

    @Test func museReportsBothWindows() async throws {
        let report = try await report(.muse, script: Self.help + """
            echo '{"schemaVersion":1,"allowance":{"tier":"Power","window":{"usedPercent":7,"resetsAtMs":null},"weekly":{"usedPercent":40,"resetsAtMs":1796000000000}}}'
            """)
        #expect(report.meters.map(\.window) == [.fiveHour, .weekly])
        #expect(report.meters[0].resetsAt == nil)
        #expect(report.meters[1].resetsAt == Date(timeIntervalSince1970: 1_796_000_000))
        #expect(throws: UsageError.notSignedIn(.muse)) {
            try MuseUsage.report(from: self.data(#"{"schemaVersion":1,"allowance":null,"reason":"not_logged_in"}"#))
        }
    }

    @Test(arguments: [UsageProvider.grok, .muse])
    func oldToolsNeverReceiveUsageAsAPrompt(provider: UsageProvider) async throws {
        let marker = folder.appending(path: "prompted")
        await #expect(throws: UsageError.toolOutdated(provider)) {
            try await self.report(provider, script: """
                if [[ "$1" == --help ]]; then printf 'Commands:\n  login  Sign in and see usage\n'; exit; fi
                touch '\(marker.path)'
                """)
        }
        #expect(!FileManager.default.fileExists(atPath: marker.path))
    }

    @Test func deepSeekReportsTheBalance() throws {
        let report = try DeepSeekUsage.report(from: data("""
            {"is_available": true, "balance_infos": [
            {"currency": "CNY", "total_balance": "0.00", "granted_balance": "0", "topped_up_balance": "0"},
            {"currency": "USD", "total_balance": "110.25", "granted_balance": "10", "topped_up_balance": "100.25"}]}
            """))
        #expect(report.balance == .init(amount: Decimal(string: "110.25")!, currency: "USD"))
    }

    @Test func openRouterCombinesKeyLimitAndBalance() throws {
        let key = data(#"{"data": {"limit": 100, "limit_remaining": 74.5, "limit_reset": "monthly", "usage": 25.5}}"#)
        let credits = data(#"{"data": {"total_credits": 100.5, "total_usage": 25.75}}"#)
        let full = try OpenRouterUsage.report(key: key, credits: credits)
        #expect(full.balance == .init(amount: Decimal(string: "74.75")!, currency: "USD"))
        #expect(full.meters.map(\.window) == [.monthly])
        #expect(full.meters.map(\.remainingPercent) == [74.5])
        #expect(try OpenRouterUsage.report(key: key, credits: nil).balance == nil)
        #expect(throws: UsageError.noAllowance(.openRouter)) {
            try OpenRouterUsage.report(key: self.data(#"{"data": {"limit": null}}"#), credits: nil)
        }
    }

    @Test func openCodeReportsAllThreeWindows() throws {
        let json = """
            {"usage": {
            "rolling": {"status": "ok", "percent": 30, "resetsAt": "2026-11-21T15:00:00.000Z"},
            "weekly": {"status": "rate-limited", "percent": 100, "resetsAt": "2026-11-23T00:00:00Z"},
            "monthly": {"status": "ok", "percent": 50, "resetsAt": "2026-12-01T00:00:00.000Z"}}}
            """
        let meters = try OpenCodeGoUsage.report(from: Data(json.utf8)).meters
        #expect(meters.map(\.window) == [.fiveHour, .weekly, .monthly])
        #expect(meters.map(\.percent) == [30, 100, 50])
        #expect(meters[1].resetsAt == Date(timeIntervalSince1970: 1_795_392_000))
    }

    @Test func openCodeTriesTheActiveKeyFirst() throws {
        let json = """
            [{"active": false, "value": {"type": "key", "key": "spare"}},
            {"active": true, "value": {"type": "key", "key": "main"}},
            {"value": {"type": "oauth"}}]
            """
        #expect(try OpenCodeGoUsage.keys(from: OpenCodeGoUsage.credentials(fromExport: Data(json.utf8))) == ["main", "spare"])
    }

    private static let twoAccounts = """
        [{"id": "a", "label": "OpenCode Go", "active": true, "value": {"type": "key", "key": "main"}},
        {"id": "b", "label": "OpenCode Go", "active": false, "value": {"type": "key", "key": "spare"}},
        {"id": "c", "label": "Web", "value": {"type": "oauth"}}]
        """

    @Test func openCodeListsItsAccounts() async throws {
        let signIns = try await account(.openCodeGo, script: "echo '\(Self.twoAccounts)'").signIns()
        #expect(signIns.map(\.id) == ["a", "b"])
        #expect(signIns.map(\.label) == ["OpenCode Go", "OpenCode Go (2)"])
    }

    @Test func aChosenOpenCodeAccountNeverFallsBackToAnother() throws {
        let export = try OpenCodeGoUsage.credentials(fromExport: data(Self.twoAccounts))
        #expect(try OpenCodeGoUsage.keys(from: export, signIn: "b") == ["spare"])
        #expect(throws: UsageError.accountMissing(.openCodeGo)) {
            try OpenCodeGoUsage.keys(from: export, signIn: "gone")
        }
    }

    @Test func eachCodexFolderIsItsOwnAccount() async throws {
        let tool = try account(.chatGPT, script: #"""
            read -r _; echo '{"id":0,"result":{}}'; read -r _; read -r _
            echo '{"id":1,"result":{"rateLimits":{"primary":{"usedPercent":'"$(cat "$CODEX_HOME/percent")"',"windowDurationMins":300,"resetsAt":1}}}}'
            """#)
        var percents: [Double] = []
        for percent in [12, 80] {
            let home = folder.appending(path: "home \(percent)")
            try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
            try data("\(percent)").write(to: home.appending(path: "percent"))
            let mine = UsageAccount(
                provider: .chatGPT, location: tool.location, signIn: home.path, subscriptionID: UUID())
            percents += try await mine.source(secrets: MemorySecrets()).report().meters.map(\.percent)
        }
        #expect(percents == [12, 80])
        let missing = UsageAccount(
            provider: .chatGPT, location: tool.location, signIn: "/missing", subscriptionID: UUID())
        #expect(!missing.signInFolderExists)
        await #expect(throws: UsageError.accountMissing(.chatGPT)) {
            try await missing.source(secrets: MemorySecrets()).report()
        }
    }

    @Test(arguments: [UsageProvider.grok, .cursor])
    func eachGrokFolderIsItsOwnAccount(provider: UsageProvider) async throws {
        let tool = try account(provider, script: #"""
            if [ "$1" = --help ]; then echo "  usage  Show usage"; exit; fi
            echo '{"status":"ok","period":"weekly","usedPercent":'"$(cat "$GROK_HOME/percent")"'}'
            """#)
        var percents: [Double] = []
        for percent in [12, 80] {
            let home = folder.appending(path: "grok \(percent)")
            try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
            try data("\(percent)").write(to: home.appending(path: "percent"))
            let mine = UsageAccount(provider: provider, location: tool.location, signIn: home.path, subscriptionID: UUID())
            percents += try await mine.source(secrets: MemorySecrets()).report().meters.map(\.percent)
        }
        #expect(percents == [12, 80])
    }

    @Test func plansShareAReadingOnlyWithTheSameAccount() {
        func account(_ provider: UsageProvider, _ signIn: String?) -> UsageAccount {
            UsageAccount(provider: provider, signIn: signIn, subscriptionID: UUID())
        }
        #expect(account(.openCodeGo, "a") == account(.openCodeGo, "a"))
        #expect(account(.openCodeGo, "a") != account(.openCodeGo, "b"))
        #expect(account(.openCodeGo, "a") != account(.openCodeGo, nil))
        #expect(account(.gemini, "a") == account(.gemini, nil))
    }

    @Test func theFirstVersionOfOpenCodeIsReadFromItsFile() async throws {
        let file = folder.appending(path: "auth.json")
        let old = OpenCodeGoUsage(account: try account(.openCodeGo, script: "exit 1"), firstVersionFile: file)
        await #expect(throws: UsageError.notSignedIn(.openCodeGo)) { try await old.credentials() }
        try data(#"{"other": {"type": "oauth", "access": "x"}, "opencode-go": {"type": "api", "key": "main"}}"#).write(to: file)
        #expect(try await OpenCodeGoUsage.keys(from: old.credentials()) == ["main"])
        #expect(try await old.signIns().map(\.label) == ["OpenCode Go"])
        try data(#"{"other": {"type": "api", "key": "x"}}"#).write(to: file)
        #expect(try await old.signIns().isEmpty)
        let new = OpenCodeGoUsage(account: try account(.openCodeGo, script: "echo '[]'"), firstVersionFile: file)
        #expect(try await new.credentials().isEmpty)
    }

    @Test func toolsNeverThinkTheyRunOverSSH() {
        let inherited = ["SSH_CLIENT": "a", "SSH_CONNECTION": "b", "SSH_TTY": "c", "SSH_AUTH_SOCK": "d", "HOME": "e"]
        #expect(CommandLineTool.desktopEnvironment(from: inherited) == ["SSH_AUTH_SOCK": "d", "HOME": "e"])
    }

    @Test func openCodeWithoutKeysAsksForSignIn() async throws {
        await #expect(throws: UsageError.notSignedIn(.openCodeGo)) {
            try await self.report(.openCodeGo, script: "echo '[]'")
        }
    }

    @Test func remainingStaysWithinBounds() {
        let remaining = [0, 27, 100, 130].map {
            UsageMeter(window: .weekly, percent: $0, resetsAt: .now).remainingPercent
        }
        #expect(remaining == [100, 73, 0, 0])
    }

    @Test func antigravityShowsUnusedLimitsWithoutAResetTime() throws {
        let json = """
            {"command": {"data": {"groups": [
            {"name": "Gemini Models", "buckets": [
            {"id": "gemini-5h", "window": "5h", "remaining_fraction": 1, "reset_time": "2026-12-26T14:51:10Z"}]},
            {"name": "Claude and GPT models", "buckets": [
            {"id": "3p-weekly", "window": "weekly", "remaining_fraction": 1},
            {"id": "3p-5h", "window": "5h", "remaining_fraction": 1}]}]}}}
            """
        let groups = try AntigravityUsage.groups(from: Data(json.utf8))
        #expect(groups.map(\.id) == ["gemini", "3p"])
        #expect(groups[1].meters == [
            UsageMeter(window: .fiveHour, percent: 0, resetsAt: nil), UsageMeter(window: .weekly, percent: 0, resetsAt: nil),
        ])
    }

    @Test func antigravityKeepsItsTwoGroupsApart() throws {
        let json = """
            {"command": {"name": "usage", "data": {"groups": [
            {"name": "Gemini Models", "buckets": [
            {"id": "gemini-weekly", "window": "weekly", "remaining_fraction": 0.75, "reset_time": "2026-12-31T15:34:55Z"},
            {"id": "gemini-5h", "window": "5h", "remaining_fraction": 1, "disabled": true}]},
            {"name": "Claude and GPT models", "buckets": [
            {"id": "3p-weekly", "window": "weekly", "remaining_fraction": 0, "reset_time": "2026-12-26T06:20:39Z"}]}]}}}
            """
        let groups = try AntigravityUsage.groups(from: Data(json.utf8))
        #expect(groups.map(\.id) == ["gemini", "3p"])
        #expect(groups.map(\.name) == ["Gemini", "Claude and GPT"])
        #expect(groups.map { $0.meters.map(\.percent) } == [[25], [100]])
    }

    @Test func codexNamesItsExtraLimits() throws {
        let window = #"{"usedPercent": 25, "windowDurationMins": 300, "resetsAt": 1730947200}"#
        let line = """
            {"id": 1, "result": {"rateLimits": {"limitId": "codex", "primary": \(window)}, "rateLimitsByLimitId": {
            "spark": {"limitId": "spark", "limitName": "Spark", "primary": \(window)},
            "odd": {"limitId": "odd", "primary": {"usedPercent": 1, "windowDurationMins": 7}},
            "codex": {"limitId": "codex", "primary": \(window)}}}}
            """
        #expect(try CodexUsage.report(from: Data(line.utf8)).groups.map(\.name) == ["Codex", "Spark"])
        let single = #"{"id": 1, "result": {"rateLimits": {"primary": \#(window)}}}"#
        let report = try CodexUsage.report(from: Data(single.utf8))
        #expect(report.groups.isEmpty)
        #expect(report.meters.map(\.percent) == [25])
    }
}
