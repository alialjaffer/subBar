import Foundation
import SubbarCore
import XCTest

@testable import SubbarLinuxUI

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
