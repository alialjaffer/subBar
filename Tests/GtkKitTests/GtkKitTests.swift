import CGtk
import Glibc
import Observation
import XCTest
@testable import GtkKit

@MainActor private var gtkReady = false

@MainActor func ensureGtk() {
    if !gtkReady {
        gtk_init()
        Loop.install()
        gtkReady = true
    }
}

private func quitLoopCallback(_ data: UnsafeMutableRawPointer?) -> Int32 {
    g_main_loop_quit(OpaquePointer(data))
    return 0
}

@MainActor func runLoop(milliseconds: UInt32 = 80) {
    let loop = g_main_loop_new(nil, 0)!
    let source = g_timeout_add(milliseconds, quitLoopCallback, UnsafeMutableRawPointer(loop))
    g_main_loop_run(loop)
    g_main_loop_unref(loop)
    _ = source
}

@MainActor private func processCPUTime() -> Double {
    var value = timespec()
    clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &value)
    return Double(value.tv_sec) + Double(value.tv_nsec) / 1_000_000_000
}

@MainActor @Observable private final class Model {
    var count = 0
    var title = "hello"
    var opacity = 1.0
}

final class GtkKitTests: XCTestCase {
    func testMainLoopResumesTaskWhileLoopIsIdle() {
        MainActor.assumeIsolated {
        ensureGtk()
        let label = Label("before")
        let loop = g_main_loop_new(nil, 0)!
        let timeout = g_timeout_add(3000, quitLoopCallback, UnsafeMutableRawPointer(loop))
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 80_000_000)
            label.setText("after")
            g_main_loop_quit(loop)
        }
        g_main_loop_run(loop)
        g_source_remove(timeout)
        g_main_loop_unref(loop)
        XCTAssertEqual(label.text, "after")
        }
    }

    func testIdleCPUStaysLow() {
        MainActor.assumeIsolated {
        ensureGtk()
        let start = processCPUTime()
        runLoop(milliseconds: 400)
        XCTAssertLessThan(processCPUTime() - start, 0.05)
        }
    }

    func testLiveRebuildsOncePerTurn() {
        MainActor.assumeIsolated {
        ensureGtk()
        let model = Model()
        var builds = 0
        let live = Live {
            builds += 1
            return Label("\(model.count)")
        }
        XCTAssertEqual(builds, 1)
        model.count = 1
        model.count = 2
        model.count = 3
        runLoop()
        XCTAssertEqual(builds, 2)
        model.count = 4
        runLoop()
        XCTAssertEqual(builds, 3)
        _ = live
        }
    }

    func testAChangeInsideNeverRebuildsTheOutside() {
        MainActor.assumeIsolated {
            ensureGtk()
            let model = Model()
            var outer = 0
            var inner = 0
            let live = Live {
                outer += 1
                return Box(children: [Live {
                    inner += 1
                    return Label("\(model.count)")
                }.bind { _ in _ = model.count }])
            }
            model.count += 1
            runLoop()
            XCTAssertEqual(outer, 1)
            XCTAssertEqual(inner, 2)
            _ = live
        }
    }

    func testLiveStopsWhenDestroyed() {
        MainActor.assumeIsolated {
        ensureGtk()
        let model = Model()
        var builds = 0
        var live: Live? = Live {
            builds += 1
            return Label("\(model.count)")
        }
        XCTAssertEqual(builds, 1)
        live = nil
        model.count = 1
        runLoop()
        XCTAssertEqual(builds, 1)
        _ = live
        }
    }

    func testBindUpdatesInPlaceOncePerTurn() {
        MainActor.assumeIsolated {
        ensureGtk()
        let model = Model()
        var updates = 0
        let label = Label("x")
        label.bind { widget in
            updates += 1
            widget.opacity(model.opacity)
        }
        XCTAssertEqual(updates, 1)
        model.opacity = 0.5
        model.opacity = 0.4
        runLoop()
        XCTAssertEqual(updates, 2)
        XCTAssertEqual(gtk_widget_get_opacity(label.pointer), 0.4, accuracy: 0.001)
        }
    }

    func testEntryKeepsCursorWhenModelChanges() {
        MainActor.assumeIsolated {
        ensureGtk()
        let model = Model()
        let entry = Entry(placeholder: "name", get: { model.title }, set: { model.title = $0 })
        let editable = OpaquePointer(entry.pointer)
        XCTAssertEqual(entry.text, "hello")
        gtk_editable_set_position(editable, 2)
        model.title = "hello world"
        runLoop()
        XCTAssertEqual(entry.text, "hello world")
        XCTAssertEqual(gtk_editable_get_position(editable), 2)
        entry.text = "typed"
        XCTAssertEqual(model.title, "typed")
        XCTAssertEqual(gtk_editable_get_position(editable), 2)
        }
    }

    func testClosureAndWidgetReleasedOnce() {
        MainActor.assumeIsolated {
        ensureGtk()
        final class Marker {}
        weak var weakClosure: Marker?
        weak var weakKeep: Marker?
        var label: Label? = Label("x")
        do {
            let closureMarker = Marker()
            weakClosure = closureMarker
            label?.onClick { _ = closureMarker }
            let keepMarker = Marker()
            weakKeep = keepMarker
            label?.keep(keepMarker)
        }
        XCTAssertNotNil(weakClosure)
        XCTAssertNotNil(weakKeep)
        label = nil
        XCTAssertNil(weakClosure)
        XCTAssertNil(weakKeep)
        }
    }

    func testSignalHandlerRunsOncePerEmission() {
        MainActor.assumeIsolated {
        ensureGtk()
        var clicks = 0
        let button = Button("go", onClick: { clicks += 1 })
        gtkkit_emit(UnsafeMutableRawPointer(button.pointer), "clicked")
        XCTAssertEqual(clicks, 1)
        gtkkit_emit(UnsafeMutableRawPointer(button.pointer), "clicked")
        XCTAssertEqual(clicks, 2)
        }
    }
}
