import CGtk
import Foundation
import GtkKit
import SubbarCore
import XCTest

@testable import SubbarLinuxUI

@MainActor
private func tooWide(_ widget: UnsafeMutablePointer<GtkWidget>, path: String) -> [String] {
    var minimum: Int32 = 0
    gtk_widget_measure(widget, GTK_ORIENTATION_HORIZONTAL, -1, &minimum, nil, nil, nil)
    guard minimum > Int32(PanelMetrics.width) else { return [] }
    let here = path + "/" + String(cString: gtk_widget_get_css_name(widget))
    var found = ["\(minimum) \(here)"]
    var child = gtk_widget_get_first_child(widget)
    while let current = child {
        found += tooWide(current, path: here)
        child = gtk_widget_get_next_sibling(current)
    }
    return found
}

final class EditorScreenTests: XCTestCase {
    func testScreenBuildsForNewAndExistingSubscriptions() {
        MainActor.assumeIsolated {
            ensureEditorGtk()
            let context = makeEditorContext()
            let added = editorTestScreen(context)
            let existing = Subscription(
                name: "Cloud", price: 4, currency: "USD", cycle: .monthly, firstCharge: editorTestDay)
            let edited = editorTestScreen(context, existing)
            XCTAssertFalse(added === edited)
        }
    }

    func testTheEditorFitsThePanel() throws {
        try MainActor.assumeIsolated {
            ensureEditorGtk()
            let context = makeEditorContext()
            let screen = editorTestScreen(context)
            Styles.load(css: SharedStyle.css(for: try ListsFixture.palette(ListsFixture.context())))
            let wide = tooWide(screen.pointer, path: "")
            XCTAssertTrue(wide.isEmpty, wide.joined(separator: "\n"))
        }
    }

    func testBuildTimeWithTwoHundredSubscriptions() {
        MainActor.assumeIsolated {
            ensureEditorGtk()
            let context = makeEditorContext(subscriptions: 200)
            XCTAssertEqual(context.store.subscriptions.count, 200)
            var built: EditorScreen?
            let elapsed = ContinuousClock().measure {
                built = editorTestScreen(context)
            }
            XCTAssertNotNil(built)
            print("editor build with 200 subscriptions: \(elapsed)")
            XCTAssertLessThan(elapsed, .seconds(2))
        }
    }

    func testScreenBuildsForUsageModes() {
        MainActor.assumeIsolated {
            ensureEditorGtk()
            let context = makeEditorContext()
            var claude = Subscription(
                name: "Claude", price: 20, currency: "USD", cycle: .monthly,
                firstCharge: editorTestDay, usage: .claude)
            claude.clock = .weekly
            claude.warnBelow = 25
            var openRouter = Subscription(
                name: "OpenRouter", price: 0, currency: "USD", cycle: .monthly,
                firstCharge: editorTestDay, usage: .openRouter)
            openRouter.hasCharges = false
            openRouter.warnBelow = Decimal(5)
            let claudeScreen = editorTestScreen(context, claude)
            let apiScreen = editorTestScreen(context, openRouter)
            XCTAssertFalse(claudeScreen === apiScreen)
        }
    }
}
