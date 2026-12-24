import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState
import XCTest
@testable import SubbarLinuxUI

private struct MemoryRepository: SubscriptionRepository {
    func load() throws -> [Subscription] { [] }
    func save(_ subscriptions: [Subscription]) throws {}
}

private struct MemorySecrets: SecretStore {
    func read(_ id: UUID) throws -> String? { nil }
    func save(_ secret: String, for id: UUID) throws {}
    func delete(_ id: UUID) throws {}
}

@MainActor
final class ThemeScreenTimingTests: XCTestCase {
    private let stock = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Resources/Themes")

    private func median(_ values: [Duration]) -> Duration {
        values.sorted()[values.count / 2]
    }

    private func time(_ runs: Int, _ build: () -> Void) -> Duration {
        build()
        var values: [Duration] = []
        for _ in 0..<runs {
            let start = ContinuousClock.now
            build()
            values.append(start.duration(to: .now))
        }
        return median(values)
    }

    func testBuildingTheScreensWithTwoHundredSubscriptions() {
        XCTAssertTrue(gtk_init_check() != 0)
        let store = SubscriptionStore(repository: MemoryRepository(), secrets: MemorySecrets())
        let first = CalendarDay(year: 2026, month: 10, day: 1)
        for index in 0..<200 {
            store.save(Subscription(
                name: "Service \(index)", price: 9, currency: "USD", cycle: .monthly, firstCharge: first))
        }
        XCTAssertEqual(store.subscriptions.count, 200)
        let suite = "theme-timing-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let library = ThemeLibrary(
            stockFolder: stock,
            customFolder: FileManager.default.temporaryDirectory.appending(path: suite))
        let model = ThemeModel(library: library, defaults: defaults)
        let theme = model.selected!

        let sidebar = time(5) {
            _ = ThemeSidebar(model: model, prefersDark: { false }, defaults: defaults, onClose: {})
        }
        model.startEditing(theme, in: .light)
        let editor = time(5) {
            _ = ThemeEditor(model: model)
        }
        let palette = LinuxPalette(theme: theme, appearance: .light)
        let css = time(20) {
            _ = SharedStyle.css(for: palette) + ThemeControlsCSS.rules
        }
        let load = time(20) {
            Styles.load(css: SharedStyle.css(for: palette) + ThemeControlsCSS.rules)
        }
        print("TIMING sidebar build (median of 5): \(sidebar)")
        print("TIMING editor build (median of 5): \(editor)")
        print("TIMING stylesheet text per edit (median of 20): \(css)")
        print("TIMING stylesheet text plus Styles.load per edit (median of 20): \(load)")
    }
}
