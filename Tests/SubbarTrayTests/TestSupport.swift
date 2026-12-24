import Foundation
import CGio

@MainActor
func pump(seconds: Double) {
    let deadline = Date().addingTimeInterval(seconds)
    while Date() < deadline {
        while g_main_context_iteration(nil, 0) != 0 {}
        Thread.sleep(forTimeInterval: 0.005)
    }
}

@MainActor
@discardableResult
func pump(until condition: () -> Bool, timeout: Double) -> Bool {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        while g_main_context_iteration(nil, 0) != 0 {}
        if condition() { return true }
        Thread.sleep(forTimeInterval: 0.005)
    }
    return condition()
}

func readLog(_ path: String) -> String {
    (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
}

@MainActor
@discardableResult
func waitLog(_ path: String, contains text: String, timeout: Double = 8) -> Bool {
    pump(until: { readLog(path).contains(text) }, timeout: timeout)
}

func launchPython(_ name: String, logPath: String) throws -> Process {
    let script = Bundle.module.url(forResource: name, withExtension: "py")!
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
    process.arguments = ["-u", script.path, logPath]
    try process.run()
    return process
}

func finishProcess(_ process: Process) {
    if process.isRunning { process.terminate() }
    process.waitUntilExit()
}
