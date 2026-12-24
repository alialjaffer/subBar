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
}
