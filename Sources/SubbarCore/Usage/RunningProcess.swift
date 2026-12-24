import Foundation

enum ToolError: LocalizedError, Equatable {
    case timedOut(String)

    var errorDescription: String? {
        switch self {
        case .timedOut(let name): "\(name) did not finish in time."
        }
    }
}

final class RunningProcess {
    private static let stopGrace: TimeInterval = 2
    private static let pollInterval: TimeInterval = 0.2

    private let process: Process
    private let output: FileHandle
    private let deadline: Date
    private let exited = DispatchSemaphore(value: 0)

    init(_ process: Process, output: Pipe, timeLimit: TimeInterval) throws {
        self.process = process
        self.output = output.fileHandleForReading
        deadline = Date.now + timeLimit
        process.terminationHandler = { [exited] _ in exited.signal() }
        try ProcessSignals.withDefaultMask { try process.run() }
    }

    func nextChunk() throws -> Data? {
        while true {
            let left = try timeLeft()
            var descriptor = pollfd(fd: output.fileDescriptor, events: Int16(POLLIN), revents: 0)
            let hadExited = process.exitStatus != nil
            let ready = poll(&descriptor, 1, Int32(min(left, Self.pollInterval) * 1000))
            if ready > 0 {
                let chunk = output.availableData
                return chunk.isEmpty ? nil : chunk
            }
            if hadExited { return nil }
        }
    }

    func readToEnd() throws -> Data {
        var data = Data()
        while let chunk = try nextChunk() { data.append(chunk) }
        return data
    }

    func waitForExit() throws -> Int32 {
        while true {
            if let status = process.exitStatus { return status }
            _ = exited.wait(timeout: .now() + min(try timeLeft(), Self.pollInterval))
        }
    }

    func stop() {
        if process.exitStatus == nil {
            process.terminate()
            let limit = Date.now + Self.stopGrace
            while process.exitStatus == nil, Date.now < limit { _ = exited.wait(timeout: .now() + 0.05) }
            if process.exitStatus == nil { kill(process.processIdentifier, SIGKILL) }
        }
        let reapLimit = Date.now + Self.stopGrace
        while process.isRunning, Date.now < reapLimit { _ = exited.wait(timeout: .now() + 0.05) }
    }

    private func timeLeft() throws -> TimeInterval {
        let left = deadline.timeIntervalSinceNow
        guard left > 0 else { throw ToolError.timedOut(process.executableURL?.lastPathComponent ?? "The tool") }
        return left
    }
}
