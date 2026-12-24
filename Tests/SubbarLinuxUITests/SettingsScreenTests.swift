import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
@testable import SubbarLinuxUI
import SubbarState
import XCTest

final class SettingsScreenTests: XCTestCase {
    override func setUp() {
        MainActor.assumeIsolated { startGtk() }
    }

    func testPreferencesDefaultsMatchTheMacApp() {
        MainActor.assumeIsolated {
            let preferences = SettingsPreferences(defaults: makeSettingsDefaults("defaults"))
            XCTAssertEqual(preferences.firstWeekday, 2)
            XCTAssertFalse(preferences.showsUpcoming)
            XCTAssertFalse(preferences.iconsFollowTheme)
        }
    }

    func testPreferencesWriteThroughToDefaults() {
        MainActor.assumeIsolated {
            let defaults = makeSettingsDefaults("write")
            let preferences = SettingsPreferences(defaults: defaults)
            preferences.firstWeekday = 7
            preferences.showsUpcoming = true
            preferences.iconsFollowTheme = true
            XCTAssertEqual(defaults.integer(forKey: PreferenceKey.firstWeekday), 7)
            XCTAssertTrue(defaults.bool(forKey: PreferenceKey.showsUpcoming))
            XCTAssertTrue(defaults.bool(forKey: PreferenceKey.iconsFollowTheme))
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

    func testScreenBuildsWithTheSettingsSections() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 0, defaults: makeSettingsDefaults("screen"))
            let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-settings-login-\(UUID().uuidString)")
            let screen = SettingsScreen(
                context: context,
                transfer: SubscriptionTransfer(store: context.store, currency: context.currency, finder: AppFinder(catalog: SettingsTestCatalog())),
                version: "1.0.0",
                defaults: makeSettingsDefaults("screen-prefs"),
                launchAtLogin: LaunchAtLogin(autostartFolder: folder, executable: folder.appending(path: "subbar")),
                onClose: {},
                onQuit: {})
            XCTAssertEqual(SettingsScreen.width, 212)
            XCTAssertEqual(childCount(of: screen), 3)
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
