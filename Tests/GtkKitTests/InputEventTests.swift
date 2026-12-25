import CGtk
import Foundation
import Observation
import XCTest
@testable import GtkKit

@MainActor @Observable private final class KeyModel {
    var text = "first"
}

private func runTool(_ arguments: [String]) -> String {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = arguments
    let output = Pipe()
    process.standardOutput = output
    process.standardError = Pipe()
    try? process.run()
    process.waitUntilExit()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    return String(decoding: data, as: UTF8.self)
}

@MainActor private func pump(until done: () -> Bool, timeout: Double = 3) {
    let deadline = Date().addingTimeInterval(timeout)
    while !done() && Date() < deadline {
        while g_main_context_iteration(nil, 0) != 0 {}
        Thread.sleep(forTimeInterval: 0.01)
    }
    while g_main_context_iteration(nil, 0) != 0 {}
}

private final class Criticals {
    var messages: [String] = []
}

@MainActor private func criticals(during work: () -> Void) -> [String] {
    let criticals = Criticals()
    let handler = g_log_set_handler("Gtk", GLogLevelFlags(rawValue: 1 << 3), { _, _, message, data in
        guard let data, let message else { return }
        Unmanaged<Criticals>.fromOpaque(data).takeUnretainedValue().messages.append(String(cString: message))
    }, Unmanaged.passUnretained(criticals).toOpaque())
    work()
    g_log_remove_handler("Gtk", handler)
    return criticals.messages
}

@MainActor private func showWindow(_ window: Window) -> String {
    window.present()
    pump(until: { gtk_widget_get_mapped(window.pointer) != 0 })
    let ids = runTool(["xdotool", "search", "--pid", String(getpid()), "--onlyvisible"])
        .split(separator: "\n")
    let id = ids.last.map(String.init) ?? ""
    _ = runTool(["xdotool", "windowfocus", "--sync", id])
    pump(until: { gtk_window_is_active(window.gtkWindow) != 0 }, timeout: 2)
    return id
}

final class InputEventTests: XCTestCase {
    func testControlSFiresOnlyTheControlBinding() {
        MainActor.assumeIsolated {
            ensureGtk()
            var saves = 0
            var plainS = 0
            let window = Window(title: "keys").defaultSize(width: 200, height: 100)
                .content(Button("Focus me"))
            window.onKey("s", modifiers: .control) { saves += 1; return true }
            window.onKey("s") { plainS += 1; return true }
            _ = showWindow(window)
            _ = runTool(["xdotool", "key", "--clearmodifiers", "ctrl+s"])
            pump(until: { saves == 1 }, timeout: 2)
            XCTAssertEqual(saves, 1)
            XCTAssertEqual(plainS, 0)
            _ = runTool(["xdotool", "key", "--clearmodifiers", "s"])
            pump(until: { plainS == 1 }, timeout: 2)
            XCTAssertEqual(plainS, 1)
            XCTAssertEqual(saves, 1)
            _ = runTool(["xdotool", "key", "--clearmodifiers", "ctrl+shift+s"])
            pump(until: { false }, timeout: 0.3)
            XCTAssertEqual(saves, 1)
            window.destroy()
        }
    }

    func testHoverReportsOnlyRealExit() {
        MainActor.assumeIsolated {
            ensureGtk()
            var events: [Bool] = []
            let area = Box(.vertical).sizeRequest(width: 200, height: 100)
                .onHover { events.append($0) }
            area.append(Label("inside").sizeRequest(width: 80, height: 30))
            let window = Window(title: "hover").defaultSize(width: 400, height: 300).content(
                Box(.vertical).append(area).align(horizontal: .start, vertical: .start))
            let id = showWindow(window)
            _ = runTool(["xdotool", "mousemove", "--window", id, "20", "20"])
            pump(until: { events == [true] }, timeout: 2)
            _ = runTool(["xdotool", "mousemove", "--window", id, "60", "40"])
            pump(until: { false }, timeout: 0.3)
            XCTAssertEqual(events, [true])
            _ = runTool(["xdotool", "mousemove", "--window", id, "300", "250"])
            pump(until: { events == [true, false] }, timeout: 2)
            XCTAssertEqual(events, [true, false])
            window.destroy()
        }
    }

    func testHoverMayReplaceTheWidgetUnderThePointer() {
        MainActor.assumeIsolated {
            ensureGtk()
            let row = Box(.vertical)
            var isReplaced = false
            let button = Button(child: Label("inside").sizeRequest(width: 200, height: 100))
            button.onHover { [weak row, weak button] isInside in
                guard isInside, let row, let button else { return }
                gtk_box_remove(UnsafeMutableRawPointer(row.pointer).assumingMemoryBound(to: GtkBox.self), button.pointer)
                isReplaced = true
            }
            row.append(button)
            let window = Window(title: "replace").defaultSize(width: 400, height: 300).content(
                Box(.vertical).append(row).align(horizontal: .start, vertical: .start))
            let id = showWindow(window)
            _ = runTool(["xdotool", "mousemove", "--window", id, "350", "280"])
            pump(until: { false }, timeout: 0.3)
            let messages = criticals {
                _ = runTool(["xdotool", "mousemove", "--window", id, "20", "20"])
                pump(until: { isReplaced }, timeout: 2)
            }
            XCTAssertTrue(isReplaced)
            XCTAssertEqual(messages, [])
            window.destroy()
        }
    }

    func testBindPassesTheConcreteType() {
        MainActor.assumeIsolated {
            ensureGtk()
            let model = KeyModel()
            var seen: [String] = []
            let label = Label("first").bind { (value: Label) in
                seen.append(model.text)
                value.setText(model.text)
            }
            XCTAssertEqual(seen, ["first"])
            model.text = "second"
            pump(until: { seen.count == 2 }, timeout: 1)
            XCTAssertEqual(seen, ["first", "second"])
            XCTAssertEqual(label.text, "second")
        }
    }

    func testDropTargetsReceiveTextAndFiles() {
        MainActor.assumeIsolated {
            ensureGtk()
            var texts: [String] = []
            var files: [URL] = []
            let text = Label("text").dropTarget { texts.append($0) }
            let fileLabel = Label("files").fileDropTarget { files.append(contentsOf: $0) }
            let window = Window(title: "drop").content(Box(.vertical).append(text).append(fileLabel))
            window.present()
            pump(until: { gtk_widget_get_mapped(window.pointer) != 0 })
            guard let textTarget = gtkkit_find_drop_target(text.pointer),
                  let fileTarget = gtkkit_find_drop_target(fileLabel.pointer) else {
                XCTFail("drop targets are missing")
                return
            }
            defer {
                g_object_unref(textTarget)
                g_object_unref(fileTarget)
            }
            var textValue = GValue()
            g_value_init(&textValue, g_type_from_name("gchararray"))
            g_value_set_string(&textValue, "hello")
            XCTAssertNotEqual(gtkkit_emit_drop(textTarget, &textValue), 0)
            g_value_unset(&textValue)
            XCTAssertEqual(texts, ["hello"])
            var fileValue = GValue()
            let file = g_file_new_for_path("/tmp/subscriptions.csv")
            let fileList = gdk_file_list_new_from_list(g_slist_append(nil, UnsafeMutableRawPointer(file!)))
            g_value_init(&fileValue, gdk_file_list_get_type())
            g_value_set_boxed(&fileValue, UnsafeRawPointer(fileList!))
            g_boxed_free(gdk_file_list_get_type(), UnsafeMutableRawPointer(fileList!))
            XCTAssertNotEqual(gtkkit_emit_drop(fileTarget, &fileValue), 0)
            g_value_unset(&fileValue)
            XCTAssertEqual(files.map(\.lastPathComponent), ["subscriptions.csv"])
            window.destroy()
        }
    }

    func testModifierMaskIgnoresLockKeys() {
        MainActor.assumeIsolated {
            ensureGtk()
            let bindings = KeyBindings()
            var hits = 0
            let keyS: UInt32 = 0x73
            let shift: UInt32 = 1
            let capsLock: UInt32 = 2
            let control: UInt32 = 4
            bindings.add(keyval: keyS, modifiers: .control) { hits += 1; return true }
            XCTAssertTrue(bindings.handle(keyval: keyS, state: control | capsLock))
            XCTAssertFalse(bindings.handle(keyval: keyS, state: control | shift))
            XCTAssertFalse(bindings.handle(keyval: keyS, state: 0))
            XCTAssertEqual(hits, 1)
        }
    }

    func testUnavailableDBusServiceReportsFalse() {
        MainActor.assumeIsolated {
            ensureGtk()
            let app = Application(id: "com.subbar.gtkkit.dbuscheck")
            XCTAssertFalse(app.serviceAvailable("com.subbar.tests.does.not.exist"))
        }
    }
}
