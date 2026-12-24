import CGtk
import Foundation
import GtkKit
@testable import SubbarLinuxUI
import XCTest

private func requireGtk() -> Bool {
    gtk_init_check() != 0
}

final class ListsScreenTests: XCTestCase {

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
