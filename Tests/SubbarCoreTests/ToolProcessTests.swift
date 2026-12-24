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
        try Data(("#!/bin/bash\ncd '\(folder.path)'\n" + script).utf8).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        return try #require(CommandLineTool(at: file.path))
    }

    @Test func aToolThatIgnoresTheStopSignalIsKilled() async throws {
        let tool = try tool("trap '' TERM\necho $$ > pid\nwhile true; do sleep 0.1; done")
        let start = Date.now
        await #expect(throws: ToolError.timedOut("tool")) { try await tool.run([], timeLimit: 4) }
        #expect(Date.now.timeIntervalSince(start) < 15)
        let pid = try #require(Int32(String(contentsOf: folder.appending(path: "pid"), encoding: .utf8).trimmingCharacters(in: .newlines)))
        for _ in 0..<50 where kill(pid, 0) == 0 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(kill(pid, 0) != 0)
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
