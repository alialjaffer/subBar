import CGtk
import Foundation
import GtkKit
import XCTest

@MainActor
private func requireGtk() -> Bool {
    gtk_init_check() != 0
}

@MainActor
private func pump(seconds: Double) {
    let deadline = Date().addingTimeInterval(seconds)
    while Date() < deadline {
        while g_main_context_pending(nil) != 0 {
            _ = g_main_context_iteration(nil, 0)
        }
        Thread.sleep(forTimeInterval: 0.005)
    }
}

@MainActor
private func setAnimations(_ enabled: Bool) {
    guard let settings = gtk_settings_get_default() else { return }
    var value = GValue()
    g_value_init(&value, GType(5 << 2))
    g_value_set_boolean(&value, enabled ? 1 : 0)
    g_object_set_property(
        UnsafeMutableRawPointer(settings).assumingMemoryBound(to: GObject.self),
        "gtk-enable-animations",
        &value
    )
    g_value_unset(&value)
}

private let sampleJPEG = "/9j/4AAQSkZJRgABAQAAAAAAAAD/2wBDAAMCAgICAgMCAgIDAwMDBAYEBAQEBAgGBgUGCQgKCgkICQkKDA8MCgsOCwkJDRENDg8QEBEQCgwSExIQEw8QEBD/2wBDAQMDAwQDBAgEBAgQCwkLEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBD/wAARCAAEAAQDAREAAhEBAxEB/8QAFAABAAAAAAAAAAAAAAAAAAAACP/EABQQAQAAAAAAAAAAAAAAAAAAAAD/xAAVAQEBAAAAAAAAAAAAAAAAAAAHCf/EABQRAQAAAAAAAAAAAAAAAAAAAAD/2gAMAwEAAhEDEQA/ADoDFU3/2Q=="

final class DrawingTests: XCTestCase {
    func testTextureRGBAAndScaling() throws {
        try MainActor.assumeIsolated {
            let pixels: [UInt8] = [
                255, 0, 0, 255,
                0, 255, 0, 255,
                0, 0, 255, 255,
                255, 255, 255, 255
            ]
            let texture = try XCTUnwrap(Texture(rgba: Data(pixels), width: 2, height: 2))
            XCTAssertEqual(texture.width, 2)
            XCTAssertEqual(texture.height, 2)
            XCTAssertEqual(texture.rgba(), Data(pixels))
            let scaled = try XCTUnwrap(texture.scaled(width: 4, height: 4))
            XCTAssertEqual(scaled.width, 4)
            XCTAssertEqual(scaled.height, 4)
            XCTAssertEqual(scaled.rgba().count, 4 * 4 * 4)
            XCTAssertNil(Texture(rgba: Data([1, 2, 3]), width: 2, height: 2))
        }
    }

    func testTextureFromEncodedData() throws {
        try MainActor.assumeIsolated {
            let data = try XCTUnwrap(Data(base64Encoded: sampleJPEG))
            let texture = try XCTUnwrap(Texture(data: data))
            XCTAssertEqual(texture.width, 4)
            XCTAssertEqual(texture.height, 4)
            XCTAssertEqual(texture.rgba().count, 4 * 4 * 4)
            XCTAssertNil(Texture(data: Data("not an image".utf8)))
            XCTAssertNil(Texture(data: Data()))
        }
    }

    func testCanvasDrawsWhenShown() {
        MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk())
            var drawnWidth = 0.0
            var filled = false
            let canvas = Canvas { cairo, width, height in
                drawnWidth = width
                cairo.rectangle(x: 0, y: 0, width: width, height: height)
                cairo.fill(color: RGBA(hex: 0x336699))
                filled = true
            }
            let window = Window(title: "Canvas")
                .defaultSize(width: 220, height: 140)
                .content(canvas.expand())
            window.present()
            pump(seconds: 0.3)
            XCTAssertTrue(filled)
            XCTAssertGreaterThan(drawnWidth, 0)
            window.hide()
        }
    }

    func testPictureShowsTexture() throws {
        try MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk())
            let texture = try XCTUnwrap(Texture(rgba: Data(repeating: 255, count: 4 * 4 * 4), width: 4, height: 4))
            let picture = Picture(texture)
            let window = Window(title: "Picture").content(picture.expand())
            window.present()
            pump(seconds: 0.1)
            let replacement = try XCTUnwrap(texture.scaled(width: 8, height: 8))
            picture.setTexture(replacement)
            pump(seconds: 0.1)
            window.hide()
        }
    }

    func testTransitionSelection() {
        MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk())
            let first = Label("first")
            let second = Label("second")
            let transition = Transition([first, second], effect: .crossfade, selected: 0)
            XCTAssertEqual(transition.selectedIndex, 0)
            transition.select(1)
            XCTAssertEqual(transition.selectedIndex, 1)
            transition.selectedIndex = 0
            XCTAssertEqual(transition.selectedIndex, 0)
            transition.setChildren([Label("third")], selected: 0)
            XCTAssertEqual(transition.selectedIndex, 0)
            let slide = Transition(Label("slide"), effect: .slide(.down))
            XCTAssertEqual(slide.selectedIndex, 0)
        }
    }

    func testZoomingNeverChangesTheLayout() {
        MainActor.assumeIsolated {
            gtk_init()
            let zoomed = RotatedScaled(Box().sizeRequest(width: 40, height: 30))
            zoomed.setTransform(angleDegrees: 20, scale: 2)
            var size = GtkRequisition()
            gtk_widget_get_preferred_size(zoomed.pointer, nil, &size)
            XCTAssertEqual(size.width, 40)
            XCTAssertEqual(size.height, 30)
        }
    }

    func testRotatedScaledChildRenders() {
        MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk())
            let rotated = RotatedScaled(Label("rotated"), angleDegrees: 30, scale: 1.5)
            rotated.setTransform(angleDegrees: 45, scale: 1.0)
            let window = Window(title: "Rotated").content(rotated.margin(16))
            window.present()
            pump(seconds: 0.1)
            window.hide()
        }
    }

    func testAnimationRunsToCompletion() {
        MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk())
            setAnimations(true)
            let label = Label("animation")
            let window = Window(title: "Animation").content(label)
            window.present()
            var lastProgress = 0.0
            var completed = false
            let animation = label.animate(duration: 0.1) { progress in
                lastProgress = progress
            } completion: {
                completed = true
            }
            pump(seconds: 0.6)
            XCTAssertTrue(completed)
            XCTAssertTrue(animation.isFinished)
            XCTAssertEqual(lastProgress, 1, accuracy: 0.0001)
            window.hide()
        }
    }

    func testAnimationSkipsWhenReducedMotion() {
        MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk())
            setAnimations(false)
            defer { setAnimations(true) }
            var frames = 0
            var progressValue = 0.0
            var completed = false
            let label = Label("motion")
            let animation = label.animate(duration: 1) { progress in
                frames += 1
                progressValue = progress
            } completion: {
                completed = true
            }
            XCTAssertEqual(frames, 1)
            XCTAssertEqual(progressValue, 1, accuracy: 0.0001)
            XCTAssertTrue(completed)
            XCTAssertTrue(animation.isFinished)
        }
    }

    func testAnimationCancelStopsFrames() {
        MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk())
            setAnimations(true)
            let label = Label("cancel")
            let window = Window(title: "Cancel").content(label)
            window.present()
            var frames = 0
            let animation = label.animate(duration: 5) { _ in
                frames += 1
            }
            pump(seconds: 0.1)
            animation.cancel()
            let framesAtCancel = frames
            pump(seconds: 0.2)
            XCTAssertEqual(frames, framesAtCancel)
            XCTAssertTrue(animation.isFinished)
            window.hide()
        }
    }
}
