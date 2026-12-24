import XCTest
import SubbarTray
import Foundation

final class TrayIconTests: XCTestCase {
    static func makeLogPath() -> String {
        NSTemporaryDirectory() + "subbar-tray-\(UUID().uuidString).log"
    }

    func testRegistrationInteractionsSignalsAndRemoval() async throws {
        try await MainActor.run { try Self.registrationScenario() }
    }

    @MainActor
    private static func registrationScenario() throws {
        let log = Self.makeLogPath()
        let process = try launchPython("FakeHost", logPath: log)
        defer { finishProcess(process) }
        XCTAssertTrue(waitLog(log, contains: "watcher-ready"))

        var clicks: [Int] = []
        let menu = TrayMenu(items: [
            TrayMenuItem(label: "Open") { clicks.append(1) },
            TrayMenuItem.separator(),
            TrayMenuItem(label: "Check", checkmark: true) { clicks.append(3) },
            TrayMenuItem(label: "Off", enabled: false) { clicks.append(4) },
        ])
        var activations: [(Int, Int, String?)] = []
        var scrolls: [(Int, String)] = []
        var shownChanges: [Bool] = []
        let icon = TrayIcon(id: "demo", title: "Initial", iconName: "icon1", iconThemePath: "/icons", menu: menu) { x, y, token in
            activations.append((x, y, token))
        }
        icon.onScroll = { delta, orientation in scrolls.append((delta, orientation)) }
        icon.onShownChanged = { shownChanges.append($0) }

        XCTAssertTrue(waitLog(log, contains: "ready-for-update"))
        XCTAssertTrue(icon.isShown)
        icon.update(title: "Updated", iconName: "icon2", toolTip: "Tip", needsAttention: true)
        XCTAssertTrue(waitLog(log, contains: "host-done"))
        menu.update([TrayMenuItem(label: "Later")])
        pump(seconds: 0.2)
        icon.remove()
        XCTAssertTrue(waitLog(log, contains: "removed"))

        XCTAssertEqual(activations.count, 3)
        if activations.count == 3 {
            XCTAssertEqual(activations[0].0, 55)
            XCTAssertEqual(activations[0].1, 66)
            XCTAssertEqual(activations[0].2, "token-42")
            XCTAssertEqual(activations[1].2, "token-43")
            XCTAssertEqual(activations[2].0, 7)
            XCTAssertEqual(activations[2].1, 8)
            XCTAssertEqual(activations[2].2, "token-44")
        }
        XCTAssertEqual(clicks, [1, 3])
        XCTAssertEqual(scrolls.count, 1)
        if scrolls.count == 1 {
            XCTAssertEqual(scrolls[0].0, 3)
            XCTAssertEqual(scrolls[0].1, "vertical")
        }
        XCTAssertEqual(shownChanges, [false])
        let contents = readLog(log)
        for expected in ["OK initial", "OK updated", "OK layout", "OK item-props", "OK depth-filter", "OK properties", "OK event", "OK layout-updated", "removed"] {
            XCTAssertTrue(contents.contains(expected), "Missing \(expected) in:\n\(contents)")
        }
        XCTAssertFalse(contents.contains("FAIL"))
    }

    func testLateWatcherAndRestart() async throws {
        try await MainActor.run { try Self.lateWatcherScenario() }
    }

    @MainActor
    private static func lateWatcherScenario() throws {
        let log1 = Self.makeLogPath()
        var activations = 0
        let icon = TrayIcon(id: "late", title: "Late", iconName: "icon") { _, _, _ in activations += 1 }
        pump(seconds: 0.2)
        XCTAssertFalse(icon.isShown)

        let first = try launchPython("FakeWatcher", logPath: log1)
        defer { finishProcess(first) }
        XCTAssertTrue(waitLog(log1, contains: "registered:"))
        XCTAssertTrue(pump(until: { icon.isShown }, timeout: 4))
        XCTAssertEqual(activations, 0)

        first.terminate()
        first.waitUntilExit()
        XCTAssertTrue(pump(until: { !icon.isShown }, timeout: 4))

        let log2 = Self.makeLogPath()
        let second = try launchPython("FakeWatcher", logPath: log2)
        defer { finishProcess(second) }
        XCTAssertTrue(waitLog(log2, contains: "registered:"))
        XCTAssertTrue(pump(until: { icon.isShown }, timeout: 4))

        icon.remove()
        XCTAssertTrue(pump(until: { !icon.isShown }, timeout: 2))
    }
}
