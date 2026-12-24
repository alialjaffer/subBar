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

    func testUsageWithoutRecurringPayment() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            model.chooseKind(.usage)
            XCTAssertEqual(model.shape.kind, .usage)
            XCTAssertNil(model.draft.subscription)
            model.chooseUsage(.openRouter)
            XCTAssertEqual(model.shape.usage, .openRouter)
            XCTAssertFalse(model.shape.hasCharges)
            XCTAssertFalse(model.read { $0.showsCharges })
            let saved = model.draft.subscription
            XCTAssertEqual(saved?.hasCharges, false)
            XCTAssertEqual(saved?.price, 0)
            model.setHasCharges(true)
            XCTAssertTrue(model.shape.hasCharges)
            XCTAssertTrue(model.read { $0.showsCharges })
            XCTAssertNil(model.draft.subscription)
            model.edit { $0.price = Decimal(12) }
            XCTAssertEqual(model.draft.subscription?.price, Decimal(12))
            XCTAssertEqual(model.draft.subscription?.hasCharges, true)
        }
    }

    func testRecurringPaymentTogglePersistsAcrossProviderSwitch() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            model.chooseUsage(.claude)
            XCTAssertTrue(model.shape.hasCharges)
            model.setHasCharges(false)
            XCTAssertFalse(model.shape.hasCharges)
            XCTAssertEqual(model.draft.subscription?.hasCharges, false)
            model.chooseUsage(.chatGPT)
            XCTAssertFalse(model.shape.hasCharges)
        }
    }

    func testLimitClockChoice() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            model.chooseUsage(.claude)
            model.edit { $0.price = Decimal(20) }
            XCTAssertEqual(model.draft.clock, .fiveHour)
            let before = model.shape
            model.chooseClock(.weekly)
            XCTAssertEqual(model.shape, before)
            XCTAssertEqual(model.draft.clock, .weekly)
            XCTAssertEqual(model.draft.subscription?.clock, .weekly)
            model.chooseClock(.off)
            XCTAssertEqual(model.draft.subscription?.clock, .off)
            model.chooseUsage(.chatGPT)
            XCTAssertEqual(model.draft.clock, .fiveHour)
            model.chooseClock(.monthly)
            model.chooseUsage(nil)
            XCTAssertEqual(model.draft.subscription?.clock, .fiveHour)
        }
    }

    func testWarningLevelChoicesAndBalance() {
        MainActor.assumeIsolated {
            let model = makeEditorModel()
            model.chooseUsage(.claude)
            model.edit { $0.price = Decimal(20) }
            XCTAssertNil(model.draft.warnBelow)
            let before = model.shape
            model.setWarning(Decimal(25))
            XCTAssertEqual(model.shape, before)
            XCTAssertEqual(model.draft.subscription?.warnBelow, Decimal(25))
            model.setWarning(Decimal(0))
            XCTAssertNil(model.draft.subscription?.warnBelow)
            model.setWarning(nil)
            XCTAssertNil(model.draft.warnBelow)
            model.setWarning(Decimal(10))
            model.chooseUsage(.openRouter)
            XCTAssertNil(model.draft.warnBelow)
            model.setWarning(Decimal(string: "5.5"))
            XCTAssertEqual(model.draft.subscription?.warnBelow, Decimal(string: "5.5"))
        }
    }

    func testIconSearchDoesNotWipeCachedIcons() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-editor-search-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let context = await MainActor.run {
            ensureEditorGtk()
            return makeEditorContext(folder: folder, artworkData: editorTestPNG)
        }
        let synced = await context.icons.sync(with: [9999])
        XCTAssertTrue(synced)
        let model = await MainActor.run {
            EditorModel(subscription: nil, day: editorTestDay, mainCurrency: "USD", context: context)
        }
        await MainActor.run {
            model.changeIconQuery("Stream")
        }
        var loaded = false
        for _ in 0..<80 {
            let hasSearchIcon = await MainActor.run { context.icons.images[7001] != nil }
            if hasSearchIcon {
                loaded = true
                break
            }
            try await Task.sleep(for: .milliseconds(25))
        }
        XCTAssertTrue(loaded)
        let keptExisting = await MainActor.run { context.icons.images[9999] != nil }
        XCTAssertTrue(keptExisting)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appending(path: "9999.png").path()))
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appending(path: "7001.png").path()))
    }
}
