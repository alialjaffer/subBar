import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
import SubbarState
import XCTest
@testable import SubbarLinuxUI

@MainActor
private final class RecordingNotifier: Notifier {
    var allowed: Bool? = true
    var requests = 0
    var sent: [(id: String, title: String, body: String)] = []

    func isAllowed() async -> Bool? { allowed }

    func requestPermission() async -> Bool {
        requests += 1
        return allowed ?? false
    }

    func send(id: String, title: String, body: String) async -> Bool {
        sent.append((id: id, title: title, body: body))
        return true
    }

    let deliversWhenClosed = false
    func schedule(id: String, title: String, body: String, at date: Date) async -> Bool { allowed ?? false }
    func cancel(id: String) async {}
}

final class ShellWiringTests: XCTestCase {
    func testAChangeNeverRebuildsAnOpenScreen() throws {
        try MainActor.assumeIsolated {
            startGtk()
            let context = try ListsFixture.context()
            var builds = 0
            let panel = PanelWindow(
                context: context,
                screens: Screens(overview: { route in
                    builds += 1
                    return Label("\(route.context.store.subscriptions.count)")
                }),
                trayShown: { true }, quit: {})
            runMainLoop(milliseconds: 50)
            context.store.addExamples(in: CalendarMonth(year: 2026, month: 1))
            runMainLoop(milliseconds: 100)
            XCTAssertEqual(builds, 1)
            panel.window.destroy()
        }
    }

    func testCustomizeOpensTheEditorAndEditsKeepItOpen() throws {
        try MainActor.assumeIsolated {
            startGtk()
            let context = try ListsFixture.context()
            var shown: [Widget] = []
            let panel = PanelWindow(
                context: context,
                screens: Screens(themes: { route in
                    let side = themePanel(context: route.context, onClose: route.closeSidePanel)
                    shown.append(side)
                    return side
                }),
                trayShown: { true }, quit: {})
            panel.toggleSidePanel(.themes)
            runMainLoop(milliseconds: 50)
            XCTAssertTrue(shown.last is ThemeSidebar)
            context.themes.startEditing(try XCTUnwrap(context.themes.selected), in: .light)
            runMainLoop(milliseconds: 50)
            XCTAssertTrue(shown.last is ThemeEditor)
            context.themes.draft?.content.style.radius = 3
            runMainLoop(milliseconds: 50)
            XCTAssertEqual(shown.count, 2)
            panel.window.destroy()
        }
    }

    func testAPreferenceUpdatesWhatIsOnTheScreen() {
        MainActor.assumeIsolated {
            startGtk()
            let preferences = SettingsPreferences(defaults: makeSettingsDefaults("live"))
            var seen: [Bool] = []
            let live = Live {
                seen.append(preferences.showsUpcoming)
                return Box()
            }
            preferences.showsUpcoming.toggle()
            runMainLoop(milliseconds: 50)
            XCTAssertEqual(seen, [false, true])
            _ = live
        }
    }

    func testNothingCoversThePanel() throws {
        try MainActor.assumeIsolated {
            startGtk()
            let context = try ListsFixture.context()
            let target = Button("Target").expand()
            let panel = PanelWindow(
                context: context, screens: Screens(overview: { _ in target.sizeRequest(height: 300) }),
                trayShown: { true }, quit: {})
            panel.present()
            runMainLoop(milliseconds: 300)
            let hit = gtk_widget_pick(panel.window.pointer, 180, 150, GTK_PICK_DEFAULT)
            XCTAssertNotNil(hit)
            XCTAssertTrue(hit == target.pointer || gtk_widget_is_ancestor(hit, target.pointer) != 0)
            panel.window.destroy()
        }
    }

    func testThemeApplierCleansBackdropTempFiles() throws {
        try MainActor.assumeIsolated {
            let harness = try ThemeTestHarness()
            defer { harness.cleanup() }
            let firstPicture = try makeSampleJPEG(width: 8, height: 8, red: 200, green: 50, blue: 50)
            let secondPicture = try makeSampleJPEG(width: 8, height: 8, red: 50, green: 120, blue: 220)
            let base = try XCTUnwrap(harness.model.selected)
            harness.model.startEditing(base, in: .light)
            harness.model.draft?.content.style.backdrop = .picture
            harness.model.setPicture(firstPicture)

            let window = Window(title: "test")
            var applier: ThemeApplier? = ThemeApplier(
                context: harness.context,
                window: window,
                directory: harness.backdropFolder)
            runMainLoop(milliseconds: 30)
            var files = try harness.backdropFiles()
            XCTAssertEqual(files.count, 1)
            let firstFile = files[0]
            XCTAssertEqual(try Data(contentsOf: firstFile), firstPicture)

            harness.model.draft?.content.style.radius = 12
            runMainLoop(milliseconds: 30)
            XCTAssertEqual(try harness.backdropFiles(), [firstFile])

            harness.model.setPicture(secondPicture)
            runMainLoop(milliseconds: 30)
            files = try harness.backdropFiles()
            XCTAssertEqual(files.count, 1)
            XCTAssertNotEqual(files[0], firstFile)
            XCTAssertFalse(FileManager.default.fileExists(atPath: firstFile.path))

            harness.model.draft?.content.picture = nil
            runMainLoop(milliseconds: 30)
            XCTAssertTrue(try harness.backdropFiles().isEmpty)

            harness.model.setPicture(firstPicture)
            runMainLoop(milliseconds: 30)
            XCTAssertEqual(try harness.backdropFiles().count, 1)

            applier = nil
            XCTAssertTrue(applier == nil)
            XCTAssertTrue(try harness.backdropFiles().isEmpty)
            window.destroy()
        }
    }

    func testMakeAppContextWiresLowLimitAlerts() throws {
        try MainActor.assumeIsolated {
            XCTAssertTrue(gtk_init_check() != 0)
            let root = FileManager.default.temporaryDirectory
                .appending(path: "subbar-shell-wiring-\(UUID().uuidString)")
            let themes = root.appending(path: "Resources/Themes")
            try FileManager.default.createDirectory(at: themes, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: root) }
            let app = Application(id: "com.subbar.tests.shellwiring")
            let notifier = RecordingNotifier()
            let context = makeAppContext(folder: AppFolder(url: root), application: app, notifier: notifier)
            var done = false
            Task { @MainActor in
                await context.alerts.updatePermission()
                XCTAssertEqual(context.alerts.isAllowed, true)
                _ = await context.alerts.requestPermission()
                XCTAssertEqual(notifier.requests, 1)
                done = true
            }
            let deadline = Date().addingTimeInterval(2)
            while !done && Date() < deadline {
                RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            }
            XCTAssertTrue(done)
        }
    }

    func testPanelWindowUsesSubBarTitleAndPassesSharedOverview() {
        MainActor.assumeIsolated {
            XCTAssertTrue(gtk_init_check() != 0)
            let context = makeEditorContext()
            var capturedOverview: OverviewModel?
            var quitCalled = false
            let screens = Screens(
                overview: { route in
                    capturedOverview = route.overview
                    route.quit()
                    return Box()
                })
            let panel = PanelWindow(
                context: context,
                screens: screens,
                trayShown: { true },
                quit: { quitCalled = true })
            let windowPtr = UnsafeMutableRawPointer(panel.window.pointer).assumingMemoryBound(to: GtkWindow.self)
            let title = gtk_window_get_title(windowPtr).map { String(cString: $0) }
            XCTAssertEqual(title, "subBar")
            XCTAssertNotNil(capturedOverview)
            XCTAssertTrue(quitCalled)
            panel.window.destroy()
        }
    }
}
