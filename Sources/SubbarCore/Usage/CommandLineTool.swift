import Foundation

struct CommandLineTool: Sendable {
    struct Result: Sendable {
        let status: Int32
        let output: Data
    }

    enum Reply {
        case wait
        case send([Data])
        case finish
    }

    #if os(Linux)
    private static let systemFolders = ["/usr/local/bin", "/usr/bin", "/home/linuxbrew/.linuxbrew/bin"]
    #else
    private static let systemFolders = ["/opt/homebrew/bin", "/usr/local/bin"]
    #endif
    static let standardFolders = systemFolders + ["~/.local/bin", "~/.opencode/bin", "~/.grok/bin", "~/.bun/bin"]
    private static let timeLimit: TimeInterval = 45

    private let executable: String

    init?(at location: String) {
        let path = NSString(string: location).expandingTildeInPath
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), !isFolder.boolValue,
              FileManager.default.isExecutableFile(atPath: path)
        else { return nil }
        executable = path
    }

    static func defaultPath(of name: String) -> String {
        let candidates = standardFolders.map { $0 + "/" + name }
        return candidates.first { CommandLineTool(at: $0) != nil } ?? candidates[0]
    }

    func run(
        _ arguments: [String], environment: [String: String] = [:], timeLimit: TimeInterval = Self.timeLimit
    ) async throws -> Result {
        try await inBackground {
            let output = Pipe()
            let process = makeProcess(arguments, environment, input: FileHandle.nullDevice, output: output)
            return try withTimeLimit(timeLimit, on: process) {
                let data = output.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                return Result(status: process.terminationStatus, output: data)
            }
        }
    }

    func hasCommand(_ name: String, environment: [String: String] = [:]) async throws -> Bool {
        let help = try await run(["--help"], environment: environment)
        return String(decoding: help.output, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .contains { line in
                line.first?.isWhitespace == true && line.split(whereSeparator: \.isWhitespace).first == name[...]
            }
    }

    func converse(
        _ arguments: [String], opening: [Data], onLine: @escaping @Sendable (Data) -> Reply
    ) async throws {
        try await inBackground {
            let input = Pipe()
            let output = Pipe()
            let writer = input.fileHandleForWriting
            ProcessSignals.ignoreBrokenPipes(on: writer)
            let process = makeProcess(arguments, [:], input: input, output: output)
            try withTimeLimit(Self.timeLimit, on: process) {
                defer {
                    try? writer.close()
                    process.terminate()
                    process.waitUntilExit()
                }
                func send(_ messages: [Data]) throws {
                    for message in messages { try writer.write(contentsOf: message + Data("\n".utf8)) }
                }
                try send(opening)
                var buffer = Data()
                while case let chunk = output.fileHandleForReading.availableData, !chunk.isEmpty {
                    buffer.append(chunk)
                    while let end = buffer.firstIndex(of: UInt8(ascii: "\n")) {
                        let line = Data(buffer[..<end])
                        buffer = Data(buffer[buffer.index(after: end)...])
                        switch onLine(line) {
                        case .wait: continue
                        case .send(let messages): try send(messages)
                        case .finish: return
                        }
                    }
                }
            }
        }
    }

    private func inBackground<Value: Sendable>(_ work: @escaping @Sendable () throws -> Value) async throws -> Value {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Swift.Result(catching: work))
            }
        }
    }

    private func withTimeLimit<Value>(
        _ limit: TimeInterval, on process: Process, _ work: () throws -> Value
    ) throws -> Value {
        try ProcessSignals.withDefaultMask { try process.run() }
        let pid = process.processIdentifier
        let timeout = DispatchWorkItem { kill(pid, SIGTERM) }
        DispatchQueue.global().asyncAfter(deadline: .now() + limit, execute: timeout)
        defer { timeout.cancel() }
        return try work()
    }

    private func makeProcess(
        _ arguments: [String], _ environment: [String: String], input: Any, output: Pipe
    ) -> Process {
        let process = Process()
        process.executableURL = URL(filePath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = FileManager.default.temporaryDirectory
        process.environment = ProcessInfo.processInfo.environment
            .merging(["PATH": searchPath]) { $1 }
            .merging(environment) { $1 }
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        return process
    }

    private var searchPath: String {
        let inherited = ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin"
        let folders = Self.standardFolders.map { NSString(string: $0).expandingTildeInPath }
        return (folders + [inherited]).joined(separator: ":")
    }
}
