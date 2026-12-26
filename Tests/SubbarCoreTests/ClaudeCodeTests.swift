import Foundation
import Testing
@testable import SubbarCore

@Suite final class ClaudeCodeTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "it's " + UUID().uuidString)
    private var folder: URL { root.appending(path: "claude") }
    private var settings: URL { folder.appending(path: "settings.json") }
    private var install: ClaudeCodeInstall {
        ClaudeCodeInstall(location: folder.path, support: root.appending(path: "support"))
    }
    private let helper = URL(filePath: "/usr/bin/true")

    init() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    private func input(_ json: String) -> Data { Data(json.utf8) }

    @Test func connectCreatesMissingSettings() throws {
        #expect(install.connection == .disconnected)
        try install.connect(bundledHelper: helper)
        #expect(install.connection == .connected)
        try install.connect(bundledHelper: helper)
        #expect(install.connection == .connected)
    }

    @Test(arguments: ["{}", #"{"a": "x,]\",}"}"#, "{\n  \"model\": \"opus\",\n  \"env\": {\"A\": \"1\"}\n}\n"])
    func connectKeepsExistingText(original: String) throws {
        try Data(original.utf8).write(to: settings)
        try install.connect(bundledHelper: helper)
        #expect(install.connection == .connected)
        let text = try String(contentsOf: settings, encoding: .utf8)
        #expect(text.hasSuffix(String(original.dropFirst())))
        let backup = folder.appending(path: "settings.json.before-subbar")
        #expect(try String(contentsOf: backup, encoding: .utf8) == original)
    }

    @Test func connectWritesThroughASymlink() throws {
        let real = root.appending(path: "dotfiles.json")
        try Data("{}".utf8).write(to: real)
        try FileManager.default.createSymbolicLink(at: settings, withDestinationURL: real)
        try install.connect(bundledHelper: helper)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: settings.path) == real.path)
        #expect(try String(contentsOf: real, encoding: .utf8).contains("statusLine"))
    }

    @Test(arguments: [
        (#"{"statusLine": {"type": "command", "command": "mine.sh"}}"#, ClaudeCodeInstall.Connection.otherStatusLine),
        (#"{"a": [1,],}"#, .unreadableSettings),
    ])
    func connectNeverTouchesSettingsItCannotExtend(
        original: String, expected: ClaudeCodeInstall.Connection
    ) throws {
        try Data(original.utf8).write(to: settings)
        #expect(install.connection == expected)
        #expect(throws: ClaudeCodeInstall.ConnectionError.self) {
            try self.install.connect(bundledHelper: self.helper)
        }
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
    }

    @Test func commandSurvivesTheShell() throws {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(filePath: "/bin/sh")
        process.arguments = ["-c", "printf '%s|' " + install.command]
        process.standardOutput = pipe
        try process.run()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        let helperPath = root.appending(path: "support/bin/subbar-statusline").path
        #expect(output == helperPath + "|" + folder.standardizedFileURL.path + "|")
    }

    @Test func recordsLimitsPerFolderAndRefillsFinishedWindows() async throws {
        let summary = try install.record(input("""
            {"model": {"id": "x"}, "rate_limits": {
            "five_hour": {"used_percentage": 23.5, "resets_at": 1000},
            "seven_day": {"used_percentage": 41, "resets_at": 5000}}}
            """))
        #expect(summary == "5h 77% left  week 59% left")
        #expect(try install.record(input("{}")).isEmpty)

        func meters(at time: TimeInterval) async throws -> [UsageMeter] {
            try await ClaudeCodeUsage(install: install, now: { Date(timeIntervalSince1970: time) }).report().meters
        }
        #expect(try await meters(at: 500).map(\.percent) == [23.5, 41])
        #expect(try await meters(at: 2000) == [
            UsageMeter(window: .fiveHour, percent: 0, resetsAt: nil),
            UsageMeter(window: .weekly, percent: 41, resetsAt: Date(timeIntervalSince1970: 5000)),
        ])
        await #expect(throws: UsageError.noRecentData) { try await meters(at: 9000) }

        let weekOnly = #"{"rate_limits": {"seven_day": {"used_percentage": 50, "resets_at": 5000}}}"#
        #expect(try install.record(input(weekOnly)) == "week 50% left")
        #expect(try await meters(at: 500).map(\.percent) == [23.5, 50])
        #expect(try await meters(at: 2000).map(\.percent) == [0, 50])

        let other = ClaudeCodeInstall(location: root.path, support: root.appending(path: "support"))
        await #expect(throws: UsageError.notConnected) { try await ClaudeCodeUsage(install: other).report() }
    }
}
