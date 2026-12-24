import Foundation

struct CommandLineTool: Sendable {
    struct Result: Sendable {
        let status: Int32
        let output: Data
    }

    static let standardFolders = [
        "/opt/homebrew/bin", "/usr/local/bin", "~/.local/bin", "~/.opencode/bin", "~/.bun/bin",
    ]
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

    func run(_ arguments: [String], environment: [String: String] = [:]) async throws -> Result {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Swift.Result { try runBlocking(arguments, environment) })
            }
        }
    }

    private func runBlocking(_ arguments: [String], _ environment: [String: String]) throws -> Result {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(filePath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = FileManager.default.temporaryDirectory
        process.environment = ProcessInfo.processInfo.environment
            .merging(["PATH": searchPath]) { _, new in new }
            .merging(environment) { _, new in new }
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()

        let pid = process.processIdentifier
        let timeout = DispatchWorkItem { kill(pid, SIGTERM) }
        DispatchQueue.global().asyncAfter(deadline: .now() + Self.timeLimit, execute: timeout)
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        timeout.cancel()
        return Result(status: process.terminationStatus, output: data)
    }

    private var searchPath: String {
        let inherited = ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin"
        let folders = Self.standardFolders.map { NSString(string: $0).expandingTildeInPath }
        return (folders + [inherited]).joined(separator: ":")
    }
}
