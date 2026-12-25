import Foundation
import Testing
@testable import SubbarCore

@Suite final class ToolProcessTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    private func tool(_ script: String) throws -> CommandLineTool {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "tool")
        try ToolScript.write("cd '\(folder.path)'\n" + script, to: file)
        return try #require(CommandLineTool(at: file.path))
    }

    private func runUntilStopped(_ tool: CommandLineTool) async throws -> TimeInterval {
        for limit: TimeInterval in [2, 8, 30] {
            let start = Date.now
            await #expect(throws: ToolError.timedOut("tool")) { try await tool.run([], timeLimit: limit) }
            if FileManager.default.fileExists(atPath: folder.appending(path: "ready").path) {
                return Date.now.timeIntervalSince(start) - limit
            }
        }
        throw CancellationError()
    }

    @Test func aToolThatIgnoresTheStopSignalIsKilled() async throws {
        let tool = try tool("trap '' TERM\necho $$ > ready\nwhile true; do sleep 0.1; done")
        let overtime = try await runUntilStopped(tool)
        #expect(overtime < 11)
        let pid = try #require(Int32(String(contentsOf: folder.appending(path: "ready"), encoding: .utf8).trimmingCharacters(in: .newlines)))
        for _ in 0..<50 where Self.isRunning(pid) { try await Task.sleep(for: .milliseconds(50)) }
        #expect(!Self.isRunning(pid))
    }

    private static func isRunning(_ pid: Int32) -> Bool {
        guard kill(pid, 0) == 0 else { return false }
        guard let status = try? String(contentsOfFile: "/proc/\(pid)/status", encoding: .utf8) else { return true }
        return !status.contains("State:\tZ")
    }

    @Test func aToolCanCleanUpWhenItIsStopped() async throws {
        let tool = try tool("trap 'touch stopped; exit' TERM\ntouch ready\nwhile true; do sleep 0.1; done")
        _ = try await runUntilStopped(tool)
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "stopped").path))
    }

    @Test func aLeftoverChildDoesNotHoldUpTheAnswer() async throws {
        let start = Date.now
        let result = try await tool("sleep 20 &\necho hi").run([])
        #expect(String(decoding: result.output, as: UTF8.self) == "hi\n")
        #expect(result.status == 0)
        #expect(Date.now.timeIntervalSince(start) < 8)
    }

    @Test func longOutputArrivesWhole() async throws {
        let result = try await tool("head -c 3000000 /dev/zero").run([])
        #expect(result.output.count == 3_000_000)
    }

    @Test func helpIsReadOnceForEachVersion() async throws {
        let help = "[ \"$1\" = --help ] && { echo x >> asked; echo '  usage  Show usage'; }\nexit 0"
        for _ in 0..<3 { #expect(try await tool(help + "\n").hasCommand("usage")) }
        let first = try String(contentsOf: folder.appending(path: "asked"), encoding: .utf8).count
        let same = try tool(help)
        for _ in 0..<3 { #expect(try await same.hasCommand("usage")) }
        #expect(try String(contentsOf: folder.appending(path: "asked"), encoding: .utf8).count == first + 2)
        #expect(try await !same.hasCommand("missing"))
    }
}
