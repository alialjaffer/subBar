import CGtk
import Foundation
import GtkKit
@testable import SubbarCore
import SubbarLinuxStyle
@testable import SubbarLinuxUI
import XCTest

final class SharedPartsTests: XCTestCase {
    override func setUp() {
        MainActor.assumeIsolated { startGtk() }
    }

    func testSegmentedChoiceMovesHighlightOnClick() {
        MainActor.assumeIsolated {
            var chosen = "a"
            let choice = SegmentedChoice(
                options: [("a", "One"), ("b", "Two"), ("c", "Three")],
                selection: "a"
            ) { chosen = $0 }
            let first = firstChild(of: choice)!
            let second = gtk_widget_get_next_sibling(first)!
            let third = gtk_widget_get_next_sibling(second)!

            XCTAssertTrue(hasClass("selected", on: first))
            XCTAssertFalse(hasClass("selected", on: second))
            XCTAssertFalse(hasClass("selected", on: third))

            gtkkit_emit(UnsafeMutableRawPointer(second), "clicked")
            XCTAssertEqual(chosen, "b")
            XCTAssertFalse(hasClass("selected", on: first))
            XCTAssertTrue(hasClass("selected", on: second))
            XCTAssertFalse(hasClass("selected", on: third))

            gtkkit_emit(UnsafeMutableRawPointer(third), "clicked")
            XCTAssertEqual(chosen, "c")
            XCTAssertFalse(hasClass("selected", on: second))
            XCTAssertTrue(hasClass("selected", on: third))
        }
    }

    func testToggleRowSetsAccessibleLabelOnSwitch() throws {
        try XCTSkipIf(
            ProcessInfo.processInfo.environment["GTK_A11Y"] == "none",
            "GTK_A11Y=none disables accessible property storage")
        MainActor.assumeIsolated {
            let bare = Toggle()
            XCTAssertEqual(gtk_test_accessible_has_property(OpaquePointer(bare.pointer), GTK_ACCESSIBLE_PROPERTY_LABEL), 0)

            let row = ToggleRow(label: "Show upcoming", isOn: false) { _ in }
            let labelWidget = firstChild(of: row)!
            let toggleWidget = gtk_widget_get_next_sibling(labelWidget)!
            XCTAssertEqual(gtk_test_accessible_has_property(OpaquePointer(toggleWidget), GTK_ACCESSIBLE_PROPERTY_LABEL), 1)
        }
    }

    func testSubscriptionRowShowsPencilOnlyWhileHovered() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 0, defaults: makeSettingsDefaults("row-hover"))
            let subscription = Subscription(
                name: "Test", price: 10, currency: "USD", cycle: .monthly, firstCharge: CalendarDay(.now))
            let live = subscriptionRow(subscription, detail: "Monthly", context: context, isPaid: nil) {}
            let row = firstChild(of: live)!
            let mark = lastChild(of: row)!
            let motion = findMotionController(on: row)
            XCTAssertNotNil(motion)
            XCTAssertEqual(gtk_widget_get_visible(mark), 0)

            emitMotionEnter(motion!, x: 8, y: 8)
            while g_main_context_iteration(nil, 0) != 0 {}
            XCTAssertEqual(gtk_widget_get_visible(mark), 1)

            emitMotionLeave(motion!)
            while g_main_context_iteration(nil, 0) != 0 {}
            XCTAssertEqual(gtk_widget_get_visible(mark), 0)
        }
    }

    func testSubscriptionRowKeepsPaidMarkVisibleRegardlessOfHover() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 0, defaults: makeSettingsDefaults("row-paid"))
            let subscription = Subscription(
                name: "Test", price: 10, currency: "USD", cycle: .monthly, firstCharge: CalendarDay(.now))
            let live = subscriptionRow(subscription, detail: "Monthly", context: context, isPaid: true) {}
            let row = firstChild(of: live)!
            let mark = lastChild(of: row)!
            let motion = findMotionController(on: row)
            XCTAssertNotNil(motion)
            XCTAssertEqual(gtk_widget_get_visible(mark), 1)

            emitMotionEnter(motion!, x: 8, y: 8)
            XCTAssertEqual(gtk_widget_get_visible(mark), 1)

            emitMotionLeave(motion!)
            XCTAssertEqual(gtk_widget_get_visible(mark), 1)
        }
    }

    func testTileStyleUsesIconRoundnessWithoutOverflowAndLoadsCleanly() {
        MainActor.assumeIsolated {
            let base = ThemeColors(
                background: HexColor("#FFFFFF")!,
                card: HexColor("#F7F7F7")!,
                cardEdge: HexColor("#EEEEEE")!,
                border: HexColor("#DDDDDD")!,
                control: HexColor("#ECECEC")!,
                badge: HexColor("#333333")!,
                text: HexColor("#111111")!,
                secondaryText: HexColor("#666666")!,
                mutedText: HexColor("#999999")!,
                accent: HexColor("#3366FF")!,
                accentText: HexColor("#FFFFFF")!,
                good: HexColor("#22AA55")!,
                warning: HexColor("#DD8800")!,
                critical: HexColor("#CC2233")!,
                highlight: nil,
                highlightText: nil,
                rings: nil,
                washes: nil)
            var style = ThemeStyle()
            style.iconRoundness = 0.35
            let palette = LinuxPalette(base, style: style)
            let css = TileStyle.rules(for: palette)
            XCTAssertTrue(css.contains(".icon-tile { border-radius: 35%; }"))
            XCTAssertTrue(css.contains(".icon-tile-round { border-radius: 50%; }"))
            XCTAssertFalse(css.contains("overflow"))

            let provider = gtk_css_provider_new()!
            defer { g_object_unref(provider) }
            var hadError = false
            let box = CSSParseFlag()
            connectParseError(provider, flag: box)
            gtk_css_provider_load_from_string(provider, css)
            hadError = box.failed
            XCTAssertFalse(hadError, "GTK rejected TileStyle CSS: \(box.message)")
        }
    }

    func testSubscriptionIconClipsImageToRoundness() {
        MainActor.assumeIsolated {
            let size = 40
            var rgba = Data(count: size * size * 4)
            rgba.withUnsafeMutableBytes { raw in
                let bytes = raw.bindMemory(to: UInt8.self)
                for index in 0..<(size * size) {
                    bytes[index * 4] = 220
                    bytes[index * 4 + 1] = 60
                    bytes[index * 4 + 2] = 90
                    bytes[index * 4 + 3] = 255
                }
            }
            let icon = PixelIcon(width: size, height: size, rgba: rgba)!
            let surface = ClippedIconSurface(image: icon)!

            let round = renderIcon(surface: surface, size: size, roundness: 0.5, edge: nil)
            XCTAssertEqual(pixelAlpha(in: round, width: size, x: 0, y: 0), 0)
            XCTAssertEqual(pixelAlpha(in: round, width: size, x: size - 1, y: 0), 0)
            XCTAssertEqual(pixelAlpha(in: round, width: size, x: 0, y: size - 1), 0)
            XCTAssertEqual(pixelAlpha(in: round, width: size, x: size / 2, y: size / 2), 255)

            let rounded = renderIcon(surface: surface, size: size, roundness: 0.23, edge: nil)
            XCTAssertEqual(pixelAlpha(in: rounded, width: size, x: 0, y: 0), 0)
            XCTAssertEqual(pixelAlpha(in: rounded, width: size, x: size / 2, y: size / 2), 255)

            let square = renderIcon(surface: surface, size: size, roundness: 0.0, edge: nil)
            XCTAssertEqual(pixelAlpha(in: square, width: size, x: 1, y: 1), 255)
            XCTAssertEqual(pixelAlpha(in: square, width: size, x: size / 2, y: size / 2), 255)
        }
    }

    func testSubscriptionIconUsesEdgeColorWhenReshaped() {
        MainActor.assumeIsolated {
            let size = 40
            var rgba = Data(count: size * size * 4)
            rgba.withUnsafeMutableBytes { raw in
                let bytes = raw.bindMemory(to: UInt8.self)
                for index in 0..<(size * size) {
                    bytes[index * 4] = 20
                    bytes[index * 4 + 1] = 180
                    bytes[index * 4 + 2] = 90
                    bytes[index * 4 + 3] = 255
                }
            }
            let icon = PixelIcon(width: size, height: size, rgba: rgba)!
            XCTAssertNil(SubscriptionIcon.edgeColor(for: icon, roundness: ThemeStyle().iconRoundness, isRound: false))
            XCTAssertNotNil(SubscriptionIcon.edgeColor(for: icon, roundness: 0.5, isRound: true))
            XCTAssertNotNil(SubscriptionIcon.edgeColor(for: icon, roundness: 0.05, isRound: false))
        }
    }
}

@MainActor
private func renderIcon(surface: ClippedIconSurface, size: Int, roundness: Double, edge: HexColor?) -> [UInt32] {
    let output = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, Int32(size), Int32(size))!
    defer { cairo_surface_destroy(output) }
    let context = cairo_create(output)!
    defer { cairo_destroy(context) }
    SubscriptionIcon.draw(
        surface: surface, on: context, width: Double(size), height: Double(size),
        roundness: roundness, edge: edge)
    cairo_surface_flush(output)
    let stride = Int(cairo_image_surface_get_stride(output))
    let base = cairo_image_surface_get_data(output)!
    var pixels = [UInt32](repeating: 0, count: size * size)
    for row in 0..<size {
        let source = base.advanced(by: row * stride)
            .withMemoryRebound(to: UInt32.self, capacity: size) { $0 }
        for column in 0..<size {
            pixels[row * size + column] = source[column]
        }
    }
    return pixels
}

private func pixelAlpha(in pixels: [UInt32], width: Int, x: Int, y: Int) -> UInt32 {
    (pixels[y * width + x] >> 24) & 0xFF
}

@MainActor
private func hasClass(_ name: String, on widget: UnsafeMutablePointer<GtkWidget>) -> Bool {
    name.withCString { gtk_widget_has_css_class(widget, $0) != 0 }
}

@MainActor
private func lastChild(of widget: UnsafeMutablePointer<GtkWidget>) -> UnsafeMutablePointer<GtkWidget>? {
    var current = gtk_widget_get_first_child(widget)
    var last = current
    while let next = current {
        last = next
        current = gtk_widget_get_next_sibling(next)
    }
    return last
}

@MainActor
private func findMotionController(on widget: UnsafeMutablePointer<GtkWidget>) -> UnsafeMutableRawPointer? {
    guard let list = gtk_widget_observe_controllers(widget) else { return nil }
    defer { g_object_unref(UnsafeMutableRawPointer(list)) }
    let count = g_list_model_get_n_items(list)
    let motionType = gtk_event_controller_motion_get_type()
    for index in 0..<count {
        guard let item = g_list_model_get_item(list, index) else { continue }
        if g_type_check_instance_is_a(UnsafeMutableRawPointer(item).assumingMemoryBound(to: GTypeInstance.self), motionType) != 0 {
            g_object_unref(item)
            return item
        }
        g_object_unref(item)
    }
    return nil
}

private func emitMotionEnter(_ controller: UnsafeMutableRawPointer, x: Double, y: Double) {
    var args = [GValue(), GValue(), GValue()]
    g_value_init(&args[0], gtk_event_controller_motion_get_type())
    g_value_set_object(&args[0], controller)
    g_value_init(&args[1], g_type_from_name("gdouble"))
    g_value_set_double(&args[1], x)
    g_value_init(&args[2], g_type_from_name("gdouble"))
    g_value_set_double(&args[2], y)
    let signalId = g_signal_lookup("enter", gtk_event_controller_motion_get_type())
    g_signal_emitv(&args, signalId, 0, nil)
    for index in args.indices { g_value_unset(&args[index]) }
}

private func emitMotionLeave(_ controller: UnsafeMutableRawPointer) {
    gtkkit_emit(controller, "leave")
}

private func connectParseError(_ provider: UnsafeMutablePointer<GtkCssProvider>, flag: CSSParseFlag) {
    let userData = Unmanaged.passRetained(flag).toOpaque()
    let callback: @convention(c) (
        UnsafeMutablePointer<GtkCssProvider>?, OpaquePointer?, UnsafeMutablePointer<GError>?,
        UnsafeMutableRawPointer?
    ) -> Void = { _, _, error, data in
        guard let data else { return }
        let state = Unmanaged<CSSParseFlag>.fromOpaque(data).takeUnretainedValue()
        state.failed = true
        if let message = error?.pointee.message {
            state.message = String(cString: message)
        }
    }
    let handler = unsafeBitCast(callback, to: GCallback.self)
    let notify: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<GClosure>?) -> Void = { data, _ in
        if let data { Unmanaged<CSSParseFlag>.fromOpaque(data).release() }
    }
    g_signal_connect_data(
        UnsafeMutableRawPointer(provider), "parsing-error", handler, userData, notify, GConnectFlags(rawValue: 0))
}

private final class CSSParseFlag {
    var failed = false
    var message = ""
}
