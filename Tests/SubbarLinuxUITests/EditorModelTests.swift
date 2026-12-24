import Foundation
import SubbarCore
import XCTest

@testable import SubbarLinuxUI

@MainActor
final class EditorModelTests: XCTestCase {
    private let day = CalendarDay(year: 2026, month: 11, day: 3)

    private func model(_ subscription: Subscription? = nil) -> EditorModel {
        ensureEditorGtk()
        return EditorModel(subscription: subscription, day: day, mainCurrency: "USD", context: makeEditorContext())
    }

    func testNewSubscriptionIsUnchangedUntilEdited() {
        let model = model()
        XCTAssertFalse(model.isChanged)
        XCTAssertNil(model.draft.subscription)
        model.changeName("Netflix")
        XCTAssertTrue(model.isChanged)
    }

    func testPriceMakesTheSubscriptionSaveable() {
        let model = model()
        model.changeName("Notes")
        XCTAssertNil(model.draft.subscription)
        model.edit { $0.price = Decimal(string: "9.5") }
        XCTAssertEqual(model.draft.subscription?.price, Decimal(string: "9.5"))
    }

    func testNameSuggestsUsageAndCategoryIntoTheShape() {
        let model = model()
        model.changeName("Claude")
        XCTAssertEqual(model.shape.usage, .claude)
        model.chooseUsage(nil)
        XCTAssertNil(model.shape.usage)
    }

    func testPickUsesTheBrandNameAndListing() {
        let model = model()
        let listing = AppListing(id: 42, title: "Streamline: Movies", seller: "S", artwork: URL(filePath: "/dev/null"))
        model.pick(listing)
        XCTAssertEqual(model.draft.name, "Streamline")
        XCTAssertEqual(model.draft.appID, 42)
        XCTAssertEqual(model.shape.appID, 42)
    }

    func testOnlyOneDrawerIsOpenAtATime() {
        let model = model()
        model.toggle(.currency)
        XCTAssertEqual(model.shape.openDrawer, .currency)
        model.toggle(.firstCharge)
        XCTAssertEqual(model.shape.openDrawer, .firstCharge)
        model.toggle(.firstCharge)
        XCTAssertNil(model.shape.openDrawer)
    }

    func testEditingAFieldDoesNotChangeTheShape() {
        let model = model()
        let before = model.shape
        model.edit { $0.badge = "WRK" }
        XCTAssertEqual(model.shape, before)
        XCTAssertEqual(model.draft.badge, "WRK")
    }

    func testEditedSubscriptionKeepsItsDetails() {
        let original = Subscription(
            name: "Cloud", badge: "CLD", price: 4, currency: "EUR", cycle: .yearly,
            firstCharge: day, appID: 77, usage: .claude)
        let model = model(original)
        XCTAssertEqual(model.shape.usage, .claude)
        XCTAssertTrue(model.shape.showsDetails)
        XCTAssertFalse(model.isNew)
        XCTAssertFalse(model.isChanged)
        model.edit { $0.price = 5 }
        XCTAssertTrue(model.isChanged)
        XCTAssertEqual(model.draft.subscription?.id, original.id)
    }
}
