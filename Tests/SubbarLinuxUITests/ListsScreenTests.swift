import CGtk
import Foundation
import GtkKit
import SubbarCore
@testable import SubbarLinuxUI
import XCTest

private func requireGtk() -> Bool {
    gtk_init_check() != 0
}

@MainActor
private func collectTooltips(_ root: Widget) -> [String] {
    var result: [String] = []
    func visit(_ widget: UnsafeMutablePointer<GtkWidget>) {
        if let raw = gtk_widget_get_tooltip_text(widget) {
            result.append(String(cString: raw))
        }
        var child = gtk_widget_get_first_child(widget)
        while let current = child {
            visit(current)
            child = gtk_widget_get_next_sibling(current)
        }
    }
    visit(root.pointer)
    return result
}

final class ListsScreenTests: XCTestCase {

    func testAllSubscriptionsExcludesUsageOnlyEntries() throws {
        try MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk(), "GTK needs a display")
            let context = try ListsFixture.context()
            let palette = try ListsFixture.palette(context)
            let charged = Subscription(
                name: "Charged Plan", price: 15, currency: "USD", cycle: .monthly,
                firstCharge: CalendarDay(year: 2025, month: 1, day: 1))
            var usageOnly = Subscription(
                name: "Usage Only", price: 20, currency: "USD", cycle: .monthly,
                firstCharge: CalendarDay(year: 2025, month: 1, day: 1))
            usageOnly.hasCharges = false
            let screen = AllSubscriptionsScreen(
                subscriptions: [charged, usageOnly], today: ListsFixture.today, context: context, palette: palette,
                onEdit: { _ in }, onAdd: {}, onClose: {})
            let tooltips = collectTooltips(screen)
            XCTAssertTrue(tooltips.contains("Edit Charged Plan"))
            XCTAssertFalse(tooltips.contains("Edit Usage Only"))
        }
    }

    func testAllSubscriptionsBuildsWith200Subscriptions() throws {
        try MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk(), "GTK needs a display")
            let context = try ListsFixture.context()
            let palette = try ListsFixture.palette(context)
            let subscriptions = ListsFixture.subscriptions(count: 200)
            let clock = ContinuousClock()
            var screen: AllSubscriptionsScreen?
            let elapsed = clock.measure {
                screen = AllSubscriptionsScreen(
                    subscriptions: subscriptions, today: ListsFixture.today, context: context, palette: palette,
                    onEdit: { _ in }, onAdd: {}, onClose: {})
            }
            XCTAssertNotNil(screen)
            print("AllSubscriptions build with 200 subscriptions: \(elapsed)")
            XCTAssertLessThan(Double(elapsed.components.seconds), 2)
        }
    }

    func testStatisticsBuildsWith200Subscriptions() throws {
        try MainActor.assumeIsolated {
            XCTAssertTrue(requireGtk(), "GTK needs a display")
            let context = try ListsFixture.context()
            let palette = try ListsFixture.palette(context)
            let subscriptions = ListsFixture.subscriptions(count: 200)
            let clock = ContinuousClock()
            var screen: StatisticsScreen?
            let elapsed = clock.measure {
                screen = StatisticsScreen(
                    subscriptions: subscriptions, today: ListsFixture.today, context: context, palette: palette,
                    onEdit: { _ in }, onClose: {})
            }
            XCTAssertNotNil(screen)
            print("Statistics build with 200 subscriptions: \(elapsed)")
            XCTAssertLessThan(Double(elapsed.components.seconds), 2)
        }
    }
}
