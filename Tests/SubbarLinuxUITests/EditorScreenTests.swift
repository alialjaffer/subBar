import Foundation
import SubbarCore
import XCTest

@testable import SubbarLinuxUI

@MainActor
final class EditorScreenTests: XCTestCase {
    private let day = CalendarDay(year: 2026, month: 11, day: 3)
    private let helper = URL(filePath: "/nonexistent/subbar-statusline")

    private func screen(_ context: AppContext, _ subscription: Subscription? = nil) -> EditorScreen {
        EditorScreen(
            subscription: subscription, day: day, mainCurrency: "USD", context: context, bundledHelper: helper,
            onSave: { _, _ in }, onDelete: { _ in }, onClose: {})
    }

    func testScreenBuildsForNewAndExistingSubscriptions() {
        ensureEditorGtk()
        let context = makeEditorContext()
        let added = screen(context)
        let existing = Subscription(name: "Cloud", price: 4, currency: "USD", cycle: .monthly, firstCharge: day)
        let edited = screen(context, existing)
        XCTAssertFalse(added === edited)
    }

    func testBuildTimeWithTwoHundredSubscriptions() {
        ensureEditorGtk()
        let context = makeEditorContext(subscriptions: 200)
        XCTAssertEqual(context.store.subscriptions.count, 200)
        let clock = ContinuousClock()
        var built: EditorScreen?
        let elapsed = clock.measure {
            built = screen(context)
        }
        XCTAssertNotNil(built)
        print("editor build with 200 subscriptions: \(elapsed)")
        XCTAssertLessThan(elapsed, .seconds(2))
    }
}
