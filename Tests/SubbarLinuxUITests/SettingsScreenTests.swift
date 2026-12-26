import Foundation
import CGtk
import GtkKit
import SubbarCore
import SubbarLinuxServices
@testable import SubbarLinuxUI
@testable import SubbarState
import XCTest

private struct FakeUpdateSource: UpdateSource {
    let found: SourceCheckout.Status

    func status() async throws -> SourceCheckout.Status { found }
    func install() async throws { throw UpdateError.checkFailed }
}

@MainActor private func height(of widget: Widget) -> Int32 {
    runMainLoop(milliseconds: 50)
    var natural: Int32 = 0
    gtk_widget_measure(widget.pointer, GTK_ORIENTATION_VERTICAL, 212, nil, &natural, nil, nil)
    return natural
}

final class SettingsScreenTests: XCTestCase {
    override func setUp() {
        MainActor.assumeIsolated { startGtk() }
    }

    func testPreferencesDefaultsMatchTheMacApp() {
        MainActor.assumeIsolated {
            let preferences = SettingsPreferences(defaults: makeSettingsDefaults("defaults"))
            XCTAssertEqual(preferences.firstWeekday, 2)
            XCTAssertFalse(preferences.showsUpcoming)
        }
    }

    func testPreferencesWriteThroughToDefaults() {
        MainActor.assumeIsolated {
            let defaults = makeSettingsDefaults("write")
            let preferences = SettingsPreferences(defaults: defaults)
            preferences.firstWeekday = 7
            preferences.showsUpcoming = true
            XCTAssertEqual(defaults.integer(forKey: PreferenceKey.firstWeekday), 7)
            XCTAssertTrue(defaults.bool(forKey: PreferenceKey.showsUpcoming))
        }
    }

    func testCurrencyToggleClearsTheSearch() {
        MainActor.assumeIsolated {
            let state = SettingsState()
            state.toggleCurrencies()
            XCTAssertTrue(state.showsCurrencies)
            state.query = "eu"
            state.toggleCurrencies()
            XCTAssertFalse(state.showsCurrencies)
            XCTAssertEqual(state.query, "")
        }
    }

    func testScreenBuilds() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 0, defaults: makeSettingsDefaults("screen"))
            let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-settings-login-\(UUID().uuidString)")
            _ = SettingsScreen(
                context: context,
                transfer: SubscriptionTransfer(store: context.store, currency: context.currency, finder: AppFinder(catalog: SettingsTestCatalog())),
                version: "1.0.0",
                launchAtLogin: LaunchAtLogin(autostartFolder: folder, executable: folder.appending(path: "subbar")),
                onClose: {},
                onQuit: {})
        }
    }

    func testTheUpdateFooterKeepsItsHeight() throws {
        try MainActor.assumeIsolated {
            Styles.load(css: SharedStyle.css(for: try ListsFixture.palette(ListsFixture.context())))
            let offer = SourceCheckout.Status.available(version: "v9.9.9", changes: ["One change.", "Another change."])
            for found in [SourceCheckout.Status.current, offer] {
                let updates = UpdateModel(checkout: FakeUpdateSource(found: found))
                let footer = updateFooter(updates, version: "1.0.0")
                let card = updateCardSlot(updates)
                let before = height(of: footer)
                Task { await updates.check() }
                runMainLoop(milliseconds: 200)
                XCTAssertEqual(updates.isAvailable, found == offer)
                XCTAssertGreaterThan(before, 50)
                XCTAssertEqual(before, height(of: footer))
                XCTAssertEqual(gtk_widget_get_visible(card.pointer), 0)
                guard updates.isAvailable else { continue }
                updates.toggleNews()
                XCTAssertEqual(before, height(of: footer))
                XCTAssertEqual(gtk_widget_get_visible(card.pointer), 1)
            }
        }
    }

    func testNothingInATallWindowIsStretched() throws {
        try MainActor.assumeIsolated {
            let context = try ListsFixture.context()
            let updates = UpdateModel(checkout: FakeUpdateSource(found: .available(version: "v9.9.9", changes: [])))
            let footer = updateFooter(updates, version: "1.0.0")
            Task { await updates.check() }
            runMainLoop(milliseconds: 200)
            XCTAssertTrue(updates.isAvailable)
            let strip = LimitStrip(
                subscriptions: ListsFixture.subscriptions(count: 3), context: context, now: .now,
                palette: context.palette, openPlan: nil, onSelect: { _ in }, onEdit: { _ in })
            for widget in [footer, strip] {
                XCTAssertEqual(gtk_widget_compute_expand(widget.pointer, GTK_ORIENTATION_VERTICAL), 0)
            }
        }
    }

    func testCurrencyListRowsFollowTheSearch() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 0, defaults: makeSettingsDefaults("rows"))
            let state = SettingsState()
            state.showsCurrencies = true
            let list = currencyList(context: context, state: state)
            let rows = firstChild(of: list)!
            let all = childCount(of: Widget(rows))
            XCTAssertEqual(all, CurrencyOptions.codes(main: context.currency.main, query: "").count + 1)

            state.query = "jpy"
            runMainLoop()
            let filtered = childCount(of: Widget(firstChild(of: list)!))
            XCTAssertEqual(filtered, 1)
        }
    }

    func testCurrencyListIsEmptyWhileClosed() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 0, defaults: makeSettingsDefaults("closed"))
            let state = SettingsState()
            let list = currencyList(context: context, state: state)
            XCTAssertEqual(childCount(of: Widget(firstChild(of: list)!)), 0)
        }
    }
}
