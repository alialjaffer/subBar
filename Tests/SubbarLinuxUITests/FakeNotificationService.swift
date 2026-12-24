import Foundation
#if os(Linux)
import Glibc
#endif

final class FakeNotificationService {
    private let process: Process
    let log: URL

    init(clickable: Bool) throws {
        let script = try XCTUnwrapURL(forResource: "FakeNotifications")
        log = FileManager.default.temporaryDirectory.appending(path: "subbar-notify-\(UUID().uuidString).jsonl")
        process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["python3", script.path, log.path]
        var environment = ProcessInfo.processInfo.environment
        environment["FAKE_CLICK"] = clickable ? "1" : "0"
        process.environment = environment
        try withDefaultSignalMask { try process.run() }
    }

    func entries() -> [[String: Any]] {
        Self.entries(at: log)
    }

    static func entries(at log: URL) -> [[String: Any]] {
        guard let text = try? String(contentsOf: log, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").compactMap { line in
            try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any]
        }
    }

    func stop() {
        process.terminate()
        process.waitUntilExit()
        try? FileManager.default.removeItem(at: log)
    }
}

private func withDefaultSignalMask<Value>(_ work: () throws -> Value) rethrows -> Value {
    #if os(Linux)
    var all = sigset_t()
    var previous = sigset_t()
    sigfillset(&all)
    pthread_sigmask(SIG_UNBLOCK, &all, &previous)
    defer { pthread_sigmask(SIG_SETMASK, &previous, nil) }
    #endif
    return try work()
}

private func XCTUnwrapURL(forResource name: String) throws -> URL {
    guard let url = Bundle.module.url(forResource: name, withExtension: "py") else {
        throw CocoaError(.fileNoSuchFile)
    }
    return url
}
