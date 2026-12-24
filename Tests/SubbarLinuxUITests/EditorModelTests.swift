import Foundation
import SubbarCore
import XCTest

@testable import SubbarLinuxUI

final class EditorModelTests: XCTestCase {
    func testNewSubscriptionIsUnchangedUntilEdited() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            XCTAssertFalse(model.isChanged)
            XCTAssertNil(model.draft.subscription)
            model.changeName("Netflix")
            XCTAssertTrue(model.isChanged)
        }
    }

    func testPriceMakesTheSubscriptionSaveable() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            model.changeName("Notes")
            XCTAssertNil(model.draft.subscription)
            model.edit { $0.price = Decimal(string: "9.5") }
            XCTAssertEqual(model.draft.subscription?.price, Decimal(string: "9.5"))
        }
    }

    func testNameSuggestsUsageAndCategoryIntoTheShape() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            model.changeName("Claude")
            XCTAssertEqual(model.draft.suggestedUsage, .claude)
            XCTAssertNil(model.shape.usage)
            model.chooseUsage(.claude)
            XCTAssertEqual(model.shape.usage, .claude)
            model.chooseUsage(nil)
            XCTAssertNil(model.shape.usage)
        }
    }

    func testPickUsesTheBrandNameAndListing() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            let listing = AppListing(id: 42, title: "Streamline: Movies", seller: "S", artwork: URL(filePath: "/dev/null"))
            model.pick(listing)
            XCTAssertEqual(model.draft.name, "Streamline")
            XCTAssertEqual(model.draft.appID, 42)
            XCTAssertEqual(model.shape.appID, 42)
        }
    }

    func testOnlyOneDrawerIsOpenAtATime() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            model.toggle(.currency)
            XCTAssertEqual(model.shape.openDrawer, .currency)
            model.toggle(.firstCharge)
            XCTAssertEqual(model.shape.openDrawer, .firstCharge)
            model.toggle(.firstCharge)
            XCTAssertNil(model.shape.openDrawer)
        }
    }

    func testEditingAFieldDoesNotChangeTheShape() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            let before = model.shape
            model.edit { $0.badge = "WRK" }
            XCTAssertEqual(model.shape, before)
            XCTAssertEqual(model.draft.badge, "WRK")
        }
    }

    func testEditedSubscriptionKeepsItsDetails() {
        MainActor.assumeIsolated {
            let original = Subscription(
                name: "Cloud", badge: "CLD", price: 4, currency: "EUR", cycle: .yearly,
                firstCharge: editorTestDay, appID: 77, usage: .claude)
            let model = makeEditorModel(original)
            XCTAssertEqual(model.shape.usage, .claude)
            XCTAssertTrue(model.shape.showsDetails)
            XCTAssertFalse(model.isNew)
            XCTAssertFalse(model.isChanged)
            model.edit { $0.price = 5 }
            XCTAssertTrue(model.isChanged)
            XCTAssertEqual(model.draft.subscription?.id, original.id)
        }
    }
}
