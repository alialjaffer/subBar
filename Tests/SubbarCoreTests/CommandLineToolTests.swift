import Foundation
import Testing
@testable import SubbarCore

@Suite struct CommandLineToolTests {
    @Test func aToolThatHangsIsStopped() async throws {
        let tool = try #require(CommandLineTool(at: "/bin/bash"))
        let start = Date.now
        let result = try await tool.run(["-c", "exec sleep 20"], timeLimit: 0.5)
        #expect(result.status != 0)
        #expect(Date.now.timeIntervalSince(start) < 10)
    }
}
