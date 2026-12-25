import Foundation
import GtkKit
@testable import SubbarLinuxUI
import XCTest

@MainActor
private func makeApplication(_ name: String) -> Application {
    startGtk()
    return Application(id: "com.subbar.tests.notify.\(name)")
}

@MainActor
private func pumpMainLoop() {
    runMainLoop(milliseconds: 50)
}

@MainActor
private final class ActivationCounter {
    var count = 0
}

private func waitUntil(timeout: TimeInterval = 8, _ condition: @Sendable () async -> Bool) async -> Bool {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        await pumpMainLoop()
        if await condition() { return true }
    }
    return false
}

final class DesktopNotifierTests: XCTestCase {
    func testAScheduledNotificationArrivesUnlessItIsCancelled() async throws {
        let service = try FakeNotificationService(clickable: false)
        defer { service.stop() }
        let log = service.log
        let ready = await waitUntil { FakeNotificationService.entries(at: log).contains { $0["ready"] != nil } }
        XCTAssertTrue(ready)
        let notifier = await MainActor.run { DesktopNotifier(application: makeApplication("later")) }
        _ = await notifier.schedule(id: "a", title: "Kept", body: "Ready again.", at: .now + 0.3)
        _ = await notifier.schedule(id: "b", title: "Dropped", body: "Ready again.", at: .now + 0.3)
        await notifier.cancel(id: "b")
        @Sendable func titles() -> [String] { FakeNotificationService.entries(at: log).compactMap { $0["summary"] as? String } }
        XCTAssertFalse(titles().contains("Kept"))
        let arrived = await waitUntil { titles().contains("Kept") }
        XCTAssertTrue(arrived)
        XCTAssertFalse(titles().contains("Dropped"))
    }

    func testSendsTheNotificationThroughTheDesktopService() async throws {
        let service = try FakeNotificationService(clickable: false)
        defer { service.stop() }
        let log = service.log
        let ready = await waitUntil { FakeNotificationService.entries(at: log).contains { $0["ready"] != nil } }
        XCTAssertTrue(ready)

        let notifier = await MainActor.run { DesktopNotifier(application: makeApplication("send")) }
        let allowed = await notifier.isAllowed()
        XCTAssertEqual(allowed, true)
        let permitted = await notifier.requestPermission()
        XCTAssertTrue(permitted)
        let sent = await notifier.send(id: "netflix-limit", title: "Netflix is running low", body: "2 of 10 left")
        XCTAssertTrue(sent)

        let delivered = await waitUntil {
            FakeNotificationService.entries(at: log).contains { $0["summary"] as? String == "Netflix is running low" }
        }
        XCTAssertTrue(delivered)
        let entry = FakeNotificationService.entries(at: log).first { $0["summary"] as? String == "Netflix is running low" }
        XCTAssertEqual(entry?["body"] as? String, "2 of 10 left")
        XCTAssertEqual(entry?["app"] as? String, "subBar")
    }

    func testClickingTheNotificationActivatesTheApplication() async throws {
        let service = try FakeNotificationService(clickable: true)
        defer { service.stop() }
        let log = service.log
        let ready = await waitUntil { FakeNotificationService.entries(at: log).contains { $0["ready"] != nil } }
        XCTAssertTrue(ready)

        let (application, counter) = await MainActor.run { () -> (Application, ActivationCounter) in
            let application = makeApplication("click")
            let counter = ActivationCounter()
            application.onActivate { counter.count += 1 }
            return (application, counter)
        }
        let notifier = await MainActor.run { DesktopNotifier(application: application) }
        let sent = await notifier.send(id: "click-test", title: "Spotify is running low", body: "1 of 5 left")
        XCTAssertTrue(sent)

        let activated = await waitUntil {
            await MainActor.run { counter.count > 0 }
        }
        XCTAssertTrue(activated)
    }
}
