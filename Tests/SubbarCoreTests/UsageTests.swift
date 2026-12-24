import Foundation
import Testing
@testable import SubbarCore

@Suite struct UsageTests {
    @Test func openCodeReportsAllThreeWindows() throws {
        let json = """
            {"usage": {
            "rolling": {"status": "ok", "percent": 30, "resetsAt": "2026-11-21T15:00:00.000Z"},
            "weekly": {"status": "rate-limited", "percent": 100, "resetsAt": "2026-11-23T00:00:00Z"},
            "monthly": {"status": "ok", "percent": 50, "resetsAt": "2026-12-01T00:00:00.000Z"}}}
            """
        let meters = try OpenCodeGoUsage.meters(from: Data(json.utf8))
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
        #expect(try OpenCodeGoUsage.keys(from: Data(json.utf8)) == ["main", "spare"])
    }

    @Test func openCodeExplainsMissingToolAndKeys() async {
        let source = OpenCodeGoUsage(location: "/missing")
        await #expect(throws: UsageError.toolMissing(.openCodeGo)) { try await source.meters() }
        await #expect(throws: UsageError.notSignedIn(.openCodeGo)) { try await source.firstAccepted(of: []) }
    }

    @Test func remainingStaysWithinBounds() {
        let remaining = [0, 27, 100, 130].map {
            UsageMeter(window: .weekly, percent: $0, resetsAt: .now).remainingPercent
        }
        #expect(remaining == [100, 73, 0, 0])
    }

    @Test func antigravityReportsUsedShareOfGeminiLimitsOnly() throws {
        let json = """
            {"command": {"name": "usage", "data": {"groups": [
            {"name": "Gemini Models", "buckets": [
            {"id": "gemini-weekly", "window": "weekly", "remaining_fraction": 0.75, "reset_time": "2026-12-31T15:34:55Z"},
            {"id": "gemini-5h", "window": "5h", "remaining_fraction": 1, "disabled": true}]},
            {"name": "Claude and GPT models", "buckets": [
            {"id": "3p-weekly", "window": "weekly", "remaining_fraction": 0, "reset_time": "2026-12-26T06:20:39Z"}]}]}}}
            """
        let meters = try AntigravityUsage.meters(from: Data(json.utf8))
        #expect(meters.map(\.window) == [.weekly])
        #expect(meters.map(\.percent) == [25])
    }

    @Test func antigravityExplainsAMissingTool() async {
        await #expect(throws: UsageError.toolMissing(.gemini)) {
            try await AntigravityUsage(location: "/missing").meters()
        }
    }

    @Test func providerIsSuggestedFromTheName() {
        #expect(UsageProvider.matching("Claude Max") == .claude)
        #expect(UsageProvider.matching("OpenCode Go") == .openCodeGo)
        #expect(UsageProvider.matching("Google AI Pro") == .gemini)
        #expect(UsageProvider.matching("Netflix") == nil)
    }
}
