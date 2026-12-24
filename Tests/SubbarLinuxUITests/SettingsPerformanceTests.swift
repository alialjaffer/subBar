import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
import SubbarState
@testable import SubbarLinuxUI
import XCTest

final class SettingsPerformanceTests: XCTestCase {
    override func setUp() {
        MainActor.assumeIsolated { startGtk() }
    }

    func testBuildWithTwoHundredSubscriptions() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 200, defaults: makeSettingsDefaults("perf"))
            XCTAssertEqual(context.store.subscriptions.count, 200)
            let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-settings-perf")
            let clock = ContinuousClock()
            let elapsed = clock.measure {
                _ = SettingsScreen(
                    context: context,
                    transfer: SubscriptionTransfer(store: context.store, currency: context.currency, finder: AppFinder(catalog: SettingsTestCatalog())),
                    version: "1.0.0",
                    defaults: makeSettingsDefaults("perf-prefs"),
                    launchAtLogin: LaunchAtLogin(autostartFolder: folder),
                    onClose: {},
                    onQuit: {})
            }
            print("SETTINGS_BUILD_200_MS \(milliseconds(elapsed))")
        }
    }

    func testCurrencyRowsRebuildPerKeystroke() {
        MainActor.assumeIsolated {
            let context = makeSettingsContext(subscriptions: 200, defaults: makeSettingsDefaults("perf-rows"))
            let state = SettingsState()
            state.showsCurrencies = true
            let clock = ContinuousClock()
            let opening = clock.measure { _ = currencyList(context: context, state: state) }
            print("SETTINGS_CURRENCY_OPEN_MS \(milliseconds(opening))")
            let list = currencyList(context: context, state: state)
            let typing = clock.measure {
                state.query = "e"
                runMainLoop(milliseconds: 1)
            }
            print("SETTINGS_CURRENCY_KEY_MS \(milliseconds(typing))")
            XCTAssertGreaterThan(childCount(of: Widget(firstChild(of: list)!)), 0)
        }
    }
}
