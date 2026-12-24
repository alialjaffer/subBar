import CGtk
import XCTest
@testable import GtkKit

final class KeyStateTests: XCTestCase {
    func testKeyStateParameterIsReadAsModifierFlags() {
        var value = GValue()
        g_value_init(&value, gdk_modifier_type_get_type())
        g_value_set_flags(&value, 1 << 2)
        let state = withUnsafePointer(to: &value) { gtkkit_param_flags(UnsafeRawPointer($0), 0) }
        XCTAssertEqual(state, 1 << 2)
        XCTAssertTrue(KeyModifiers(rawValue: state).contains(.control))
        g_value_unset(&value)
    }
}
