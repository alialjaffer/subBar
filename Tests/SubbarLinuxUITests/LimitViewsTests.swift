import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState
import XCTest
@testable import GtkKit
@testable import SubbarLinuxUI

private struct StaticUsageSource: UsageSource {
    let result: Result<UsageReport, UsageError>

    func report() async throws -> UsageReport {
        try result.get()
    }
}

@MainActor
private func limitHasDisplay() -> Bool {
    gtk_init_check() != 0
}

@MainActor
private func collectLabels(in root: UnsafeMutablePointer<GtkWidget>) -> [String] {
    var labels: [String] = []
    if let typeName = String(validatingCString: gtk_widget_get_name(root)), typeName == "GtkLabel" {
        if let text = gtk_label_get_text(OpaquePointer(root)) {
            labels.append(String(cString: text))
        }
    } else if gtk_widget_has_css_class(root, "text-10-5") != 0
        || gtk_widget_has_css_class(root, "figure-10-5") != 0
        || gtk_widget_has_css_class(root, "figure-11") != 0
        || gtk_widget_has_css_class(root, "figure-14") != 0
        || gtk_widget_has_css_class(root, "title-16") != 0
        || gtk_widget_has_css_class(root, "text-11-medium") != 0
        || gtk_widget_has_css_class(root, "text-11") != 0
        || gtk_widget_has_css_class(root, "text-11-5") != 0
        || gtk_widget_has_css_class(root, "figure-13") != 0 {
        if let text = gtk_label_get_text(OpaquePointer(root)) {
            labels.append(String(cString: text))
        }
    }
    var child = gtk_widget_get_first_child(root)
    while let current = child {
        labels.append(contentsOf: collectLabels(in: current))
        child = gtk_widget_get_next_sibling(current)
    }
    return labels
}

@MainActor
private func countType(_ name: String, in root: UnsafeMutablePointer<GtkWidget>) -> Int {
    var count = gtk_widget_get_name(root).map { String(cString: $0) == name } == true ? 1 : 0
    var child = gtk_widget_get_first_child(root)
    while let current = child {
        count += countType(name, in: current)
        child = gtk_widget_get_next_sibling(current)
    }
    return count
}

@MainActor
private func hasDescendant(matching predicate: (UnsafeMutablePointer<GtkWidget>) -> Bool, in root: UnsafeMutablePointer<GtkWidget>) -> Bool {
    if predicate(root) { return true }
    var child = gtk_widget_get_first_child(root)
    while let current = child {
        if hasDescendant(matching: predicate, in: current) { return true }
        child = gtk_widget_get_next_sibling(current)
    }
    return false
}

private func makeLimitThemeJSON(limits: ThemeStyle.Limits) -> Data {
    let json = """
    {
      "name": "Test \(limits.rawValue)",
      "style": { "limits": "\(limits.rawValue)" },
      "dark": {
        "background": "#1C1C1E",
        "card": "#2C2C2E",
        "cardEdge": "#3A3A3C",
        "border": "#48484A",
        "control": "#3A3A3C",
        "badge": "#2C2C2E",
        "text": "#FFFFFF",
        "secondaryText": "#AEAEB2",
        "mutedText": "#8E8E93",
        "accent": "#0A84FF",
        "accentText": "#FFFFFF",
        "good": "#30D158",
        "warning": "#FF9F0A",
        "critical": "#FF453A"
      },
      "light": {
        "background": "#FFFFFF",
        "card": "#F2F2F7",
        "cardEdge": "#E5E5EA",
        "border": "#C7C7CC",
        "control": "#E5E5EA",
        "badge": "#FFFFFF",
        "text": "#000000",
        "secondaryText": "#3C3C43",
        "mutedText": "#8E8E93",
        "accent": "#007AFF",
        "accentText": "#FFFFFF",
        "good": "#34C759",
        "warning": "#FF9500",
        "critical": "#FF3B30"
      }
    }
    """
    return Data(json.utf8)
}

@MainActor
private func makeLimitTheme(limits: ThemeStyle.Limits) throws -> Theme {
    let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-theme-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try makeLimitThemeJSON(limits: limits).write(to: folder.appending(path: "test-\(limits.rawValue).json"))
    let library = ThemeLibrary(stockFolder: folder)
    return try XCTUnwrap(library.themes().first)
}

@MainActor
private func makeLimitContext(
    subscriptions: [Subscription],
    reports: [UsageProvider: UsageReport],
    limits: ThemeStyle.Limits
) async throws -> AppContext {
    let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-limits-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let fileName = "test-\(limits.rawValue)"
    try makeLimitThemeJSON(limits: limits).write(to: folder.appending(path: "\(fileName).json"))

    let suite = "com.subbar.limit-tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite) ?? .standard
    defaults.set("stock/\(fileName)", forKey: PreferenceKey.theme)
    let store = SubscriptionStore(
        repository: OverviewFixtureRepository(items: subscriptions),
        secrets: OverviewFixtureSecrets()
    )
    let usage = UsageMonitor { account in
        if let report = reports[account.provider] {
            return StaticUsageSource(result: .success(report))
        }
        return StaticUsageSource(result: .failure(.unavailable))
    }
    let themes = ThemeModel(library: ThemeLibrary(stockFolder: folder), defaults: defaults)
    let context = AppContext(
        store: store,
        icons: IconLibrary(catalog: OverviewFixtureCatalog(), cache: IconCache(folder: folder, catalog: OverviewFixtureCatalog())),
        usage: usage,
        currency: CurrencyModel(cache: ExchangeRateCache(), defaults: defaults, detected: "USD"),
        themes: themes,
        updates: UpdateModel(checkout: nil)
    )
    await usage.refresh(store.usageAccounts, force: true)
    return context
}

private func makeTrackedPlan(name: String, provider: UsageProvider = .claude, warnBelow: Decimal? = nil) -> Subscription {
    var plan = Subscription(
        name: name,
        price: 20,
        currency: "USD",
        cycle: .monthly,
        firstCharge: CalendarDay(year: 2026, month: 5, day: 1),
        usage: provider
    )
    plan.warnBelow = warnBelow
    return plan
}

@MainActor
private func drainMainContext() {
    while g_main_context_iteration(nil, 0) != 0 {}
}

final class LimitViewsTests: XCTestCase {
    func testDialMetricsGeometry() {
        XCTAssertEqual(LimitDialMetrics.scale(for: 53), 1, accuracy: 0.0001)
        XCTAssertEqual(LimitDialMetrics.scale(for: 106), 2, accuracy: 0.0001)
        XCTAssertEqual(LimitDialMetrics.iconSize(for: 53), 36)
        XCTAssertEqual(LimitDialMetrics.iconSize(for: 106), 72)

        XCTAssertEqual(LimitDialMetrics.tickAngle(index: 15), .pi, accuracy: 0.0001)

        let rect = LimitDialMetrics.tickRect(for: 53)
        XCTAssertEqual(rect.width, 1.8, accuracy: 0.0001)
        XCTAssertEqual(rect.height, 5, accuracy: 0.0001)
        XCTAssertEqual(rect.top, -26.5, accuracy: 0.0001)
        XCTAssertEqual(rect.radius, 0.9, accuracy: 0.0001)

        let edge = LimitDialMetrics.tickRect(for: 53, edge: 1)
        XCTAssertEqual(edge.height, 8.5, accuracy: 0.0001)
        XCTAssertEqual(edge.top, -29, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(LimitDialMetrics.margin(for: 53), rect.top - edge.top)

        let ring = LimitDialMetrics.fallbackRing(for: 53)
        XCTAssertEqual(ring.lineWidth, 1.8, accuracy: 0.0001)
        XCTAssertEqual(ring.radius, 21.6, accuracy: 0.0001)
    }

    func testStripMetricsRowsAndHeights() {
        XCTAssertEqual(LimitStripMetrics.rowCount(for: 0), 0)
        XCTAssertEqual(LimitStripMetrics.rowCount(for: 1), 1)
        XCTAssertEqual(LimitStripMetrics.rowCount(for: 5), 1)
        XCTAssertEqual(LimitStripMetrics.rowCount(for: 6), 2)
        XCTAssertEqual(LimitStripMetrics.height(for: 5), 78)
        XCTAssertEqual(LimitStripMetrics.height(for: 6), 156)

        let split = LimitStripMetrics.rows(of: [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(split, [[1, 2, 3], [4, 5, 6]])
        XCTAssertEqual(LimitStripMetrics.rows(of: [Int]()), [])

        MainActor.assumeIsolated {
            XCTAssertEqual(UsageSectionView.height(for: 0, layout: .strip), 0)
            XCTAssertEqual(UsageSectionView.height(for: 0, layout: .list), 0)
            XCTAssertEqual(UsageSectionView.height(for: 2, layout: .list), 26 + 2 * 46)
            XCTAssertEqual(UsageSectionView.height(for: 5, layout: .list), 26 + 3 * 46)
            XCTAssertEqual(UsageSectionView.height(for: 5, layout: .strip), 26 + 78)
            XCTAssertEqual(UsageSectionView.height(for: 6, layout: .strip), 26 + 156)
        }
    }

    func testDialDrawsTicksAndFallbackRing() throws {
        try MainActor.assumeIsolated {
            let palette = LinuxPalette(theme: try makeLimitTheme(limits: .strip), appearance: .dark)
            let surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, 60, 60)!
            defer { cairo_surface_destroy(surface) }
            let cr = cairo_create(surface)!
            defer { cairo_destroy(cr) }
            let cairo = Cairo(context: cr)

            drawLimitDialRing(
                cairo,
                width: 53,
                height: 53,
                timeLeft: 0.5,
                isBlocked: false,
                isLowBalance: false,
                palette: palette
            )
            cairo_surface_flush(surface)
            let tickBytes = Data(
                bytes: cairo_image_surface_get_data(surface)!,
                count: Int(cairo_image_surface_get_stride(surface)) * 60
            )
            XCTAssertTrue(tickBytes.contains { $0 != 0 })

            cairo_set_operator(cr, CAIRO_OPERATOR_CLEAR)
            cairo_paint(cr)
            cairo_set_operator(cr, CAIRO_OPERATOR_OVER)

            drawLimitDialRing(
                cairo,
                width: 53,
                height: 53,
                timeLeft: nil,
                isBlocked: false,
                isLowBalance: true,
                palette: palette
            )
            cairo_surface_flush(surface)
            let ringBytes = Data(
                bytes: cairo_image_surface_get_data(surface)!,
                count: Int(cairo_image_surface_get_stride(surface)) * 60
            )
            XCTAssertTrue(ringBytes.contains { $0 != 0 })
            XCTAssertNotEqual(tickBytes, ringBytes)
        }
    }

    func testALargeIconStaysInsideTheRing() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
            let icon = SubscriptionIcon(
                name: "A", image: PixelIcon(width: 256, height: 256, rgba: Data(repeating: 255, count: 256 * 256 * 4)),
                badge: nil, size: LimitDialMetrics.iconSize(for: 53), themed: false, isRound: true)
            var natural: Int32 = 0
            withExtendedLifetime(icon) {
                gtk_widget_measure(icon.pointer, GTK_ORIENTATION_HORIZONTAL, -1, nil, &natural, nil, nil)
            }
            XCTAssertEqual(natural, 36)
        }
    }

    func testLimitDialShowsWaitOverlayWhenBlocked() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
            let now = Date(timeIntervalSince1970: 1_700_000_000)
            let plan = makeTrackedPlan(name: "Claude")
            let blockedReport = UsageReport(meters: [
                UsageMeter(window: .fiveHour, percent: 100, resetsAt: now.addingTimeInterval(3600)),
            ])
            let context = overviewFixtureContext(subscriptions: [plan])
            let dial = limitDial(
                plan: plan,
                report: blockedReport,
                now: now,
                palette: context.palette,
                context: context
            )
            let labels = collectLabels(in: dial.pointer)
            XCTAssertTrue(labels.contains { $0.contains("1h") || $0.contains("60m") }, "labels: \(labels)")
        }
    }

    func testLimitDialRendersBadgeAboveWaitOverlay() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
            let now = Date(timeIntervalSince1970: 1_700_000_000)
            let plan = Subscription(
                name: "Claude", badge: "WRK", price: 20, currency: "USD",
                cycle: .monthly, firstCharge: CalendarDay(now), usage: .claude)
            let blockedReport = UsageReport(meters: [
                UsageMeter(window: .fiveHour, percent: 100, resetsAt: now.addingTimeInterval(3600)),
            ])
            let context = overviewFixtureContext(subscriptions: [plan])
            let dial = limitDial(
                plan: plan,
                report: blockedReport,
                now: now,
                palette: context.palette,
                context: context
            )
            let overlay = try XCTUnwrap(gtk_widget_get_last_child(dial.pointer))
            let badgeLabel = try XCTUnwrap(gtk_widget_get_last_child(overlay))
            XCTAssertEqual(gtk_label_get_text(OpaquePointer(badgeLabel)).map { String(cString: $0) }, "WRK")
            let inner = try XCTUnwrap(gtk_widget_get_first_child(overlay))
            let innerLabels = collectLabels(in: inner)
            XCTAssertTrue(innerLabels.contains { $0.contains("1h") || $0.contains("60m") })
            XCTAssertFalse(innerLabels.contains("WRK"))
        }
    }

    func testTwoGroupsHaveTheirOwnColumnsAndBells() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
            let now = Date.now
            func group(_ id: String, _ name: String, _ used: Double) -> LimitGroup {
                LimitGroup(id: id, name: name, meters: [
                    UsageMeter(window: .weekly, percent: used, resetsAt: now.addingTimeInterval(7300)),
                ])
            }
            let plan = makeTrackedPlan(name: "Gemini")
            let context = overviewFixtureContext(subscriptions: [plan])
            @MainActor func labels(_ own: Double, _ other: Double) -> [String] {
                let report = UsageReport(groups: [group("gemini", "Gemini", own), group("3p", "Claude and GPT", other)])
                let details = limitDetails(plan: plan, reading: .report(report), now: now, context: context)
                return withExtendedLifetime(details) { collectLabels(in: details.pointer) }
            }
            let oneEmpty = labels(20, 100)
            XCTAssertTrue(oneEmpty.contains("Gemini") && oneEmpty.contains("Claude and GPT"), "labels: \(oneEmpty)")
            XCTAssertTrue(oneEmpty.contains("80%") && oneEmpty.contains("0%"), "labels: \(oneEmpty)")
            XCTAssertEqual(oneEmpty.filter { $0 == "2h" }.count, 1)
            XCTAssertEqual(labels(100, 100).filter { $0 == "2h" }.count, 2)
            XCTAssertEqual(labels(20, 20).filter { $0 == "2h" }.count, 0)
        }
    }

    func testAnEmptySecondGroupNeverCoversTheIcon() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
            let now = Date.now
            let empty = UsageMeter(window: .weekly, percent: 100, resetsAt: now.addingTimeInterval(7300))
            let full = UsageMeter(window: .weekly, percent: 10, resetsAt: now.addingTimeInterval(90_000))
            let plan = makeTrackedPlan(name: "Gemini")
            let context = overviewFixtureContext(subscriptions: [plan])
            let report = UsageReport(groups: [
                LimitGroup(id: "gemini", name: "Gemini", meters: [full]), LimitGroup(id: "3p", name: "Other", meters: [empty]),
            ])
            let dial = limitDial(plan: plan, report: report, now: now, palette: context.palette, context: context)
            withExtendedLifetime(dial) { XCTAssertFalse(collectLabels(in: dial.pointer).contains("2h")) }
        }
    }

    func testLimitDetailsDisplaysBalanceMetersAndCredits() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
            let now = Date(timeIntervalSince1970: 1_700_000_000)
            let report = UsageReport(
                meters: [
                    UsageMeter(window: .fiveHour, percent: 40, resetsAt: now.addingTimeInterval(7200)),
                    UsageMeter(window: .weekly, percent: 95, resetsAt: now.addingTimeInterval(86_400)),
                ],
                balance: UsageReport.Balance(amount: 12, currency: "USD"),
                credits: UsageReport.Credits(amount: 250, coversLimits: true)
            )
            let context = overviewFixtureContext(subscriptions: [])
            let details = limitDetails(
                plan: makeTrackedPlan(name: "Claude"), reading: .report(report), now: now, context: context)
            let labels = collectLabels(in: details.pointer)
            XCTAssertTrue(labels.contains("Balance"), "labels: \(labels)")
            XCTAssertTrue(labels.contains("5-hour"), "labels: \(labels)")
            XCTAssertTrue(labels.contains("Weekly"), "labels: \(labels)")
            XCTAssertTrue(labels.contains("60%"), "labels: \(labels)")
            XCTAssertTrue(labels.contains("5%"), "labels: \(labels)")
            XCTAssertTrue(labels.contains("Credits"), "labels: \(labels)")
            XCTAssertTrue(labels.contains("250"), "labels: \(labels)")

            let problem = limitDetails(
                plan: makeTrackedPlan(name: "Claude"), reading: .problem("Could not load"), now: now, context: context)
            XCTAssertEqual(collectLabels(in: problem.pointer), ["Could not load"])

            let loading = limitDetails(
                plan: makeTrackedPlan(name: "Claude"), reading: nil, now: now, context: context)
            XCTAssertEqual(countType("GtkSpinner", in: loading.pointer), 1)
        }
    }

    func testUsageSectionStripLayoutAndCreditsAndOpenPlanToggle() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
        }
        let expectation = expectation(description: "strip test")
        Task { @MainActor in
            defer { expectation.fulfill() }
            do {
                let now = Date(timeIntervalSince1970: 1_700_000_000)
                let claude = makeTrackedPlan(name: "Claude")
                let codex = makeTrackedPlan(name: "Codex", provider: .chatGPT)
                let claudeReport = UsageReport(
                    meters: [UsageMeter(window: .fiveHour, percent: 100, resetsAt: now.addingTimeInterval(3600))],
                    credits: UsageReport.Credits(amount: 42, coversLimits: true)
                )
                let codexReport = UsageReport(
                    meters: [UsageMeter(window: .weekly, percent: 25, resetsAt: now.addingTimeInterval(86_400))]
                )
                let context = try await makeLimitContext(
                    subscriptions: [claude, codex],
                    reports: [.claude: claudeReport, .chatGPT: codexReport],
                    limits: .strip
                )
                var edited: Subscription?
                let section = UsageSectionView(context: context, now: { now }) { edited = $0 }
                XCTAssertNil(edited)
                XCTAssertNil(section.openPlanName)

                let initialLabels = collectLabels(in: section.pointer)
                XCTAssertTrue(initialLabels.contains("AI limits"), "labels: \(initialLabels)")
                XCTAssertTrue(initialLabels.contains("Remaining"), "labels: \(initialLabels)")
                XCTAssertTrue(initialLabels.contains("42 cr"), "labels: \(initialLabels)")
                XCTAssertTrue(hasDescendant(matching: { gtk_widget_get_name($0).map { String(cString: $0) == "GtkDrawingArea" } == true }, in: section.pointer))

                section.toggleOpenPlan(claude.id)
                XCTAssertEqual(section.openPlanName, "Claude")
                let openLabels = collectLabels(in: section.pointer)
                XCTAssertTrue(openLabels.contains("Claude"), "labels: \(openLabels)")
                XCTAssertTrue(openLabels.contains("Credits"), "labels: \(openLabels)")
                XCTAssertTrue(openLabels.contains("42"), "labels: \(openLabels)")
                XCTAssertTrue(openLabels.contains("5-hour"), "labels: \(openLabels)")

                section.toggleOpenPlan(claude.id)
                XCTAssertNil(section.openPlanName)
                let closedLabels = collectLabels(in: section.pointer)
                XCTAssertTrue(closedLabels.contains("Remaining"), "labels: \(closedLabels)")
            } catch {
                XCTFail("unexpected error: \(error)")
            }
        }
        wait(for: [expectation], timeout: 5)
    }

    func testUsageSectionListLayoutRendersCredits() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
        }
        let expectation = expectation(description: "list test")
        Task { @MainActor in
            defer { expectation.fulfill() }
            do {
                let now = Date(timeIntervalSince1970: 1_700_000_000)
                let claude = makeTrackedPlan(name: "Claude")
                let report = UsageReport(
                    meters: [UsageMeter(window: .fiveHour, percent: 20, resetsAt: now.addingTimeInterval(3600))],
                    credits: UsageReport.Credits(amount: 88, coversLimits: true)
                )
                let context = try await makeLimitContext(
                    subscriptions: [claude],
                    reports: [.claude: report],
                    limits: .list
                )
                let section = UsageSectionView(context: context, now: { now }) { _ in }
                let labels = collectLabels(in: section.pointer)
                XCTAssertTrue(labels.contains("AI limits"), "labels: \(labels)")
                XCTAssertTrue(labels.contains("Remaining"), "labels: \(labels)")
                XCTAssertTrue(labels.contains("5-hour"), "labels: \(labels)")
                XCTAssertTrue(labels.contains("Credits"), "labels: \(labels)")
                XCTAssertTrue(labels.contains("88"), "labels: \(labels)")
                XCTAssertTrue(hasDescendant(matching: { gtk_widget_get_name($0).map { String(cString: $0) == "GtkScrolledWindow" } == true }, in: section.pointer))

                section.setOpenPlan(claude.id)
                XCTAssertNil(section.openPlanName)
            } catch {
                XCTFail("unexpected error: \(error)")
            }
        }
        wait(for: [expectation], timeout: 5)
    }

    func testUsageSectionSinglePlanStripAutoOpensDetails() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
        }
        let expectation = expectation(description: "single plan strip")
        Task { @MainActor in
            defer { expectation.fulfill() }
            do {
                let now = Date(timeIntervalSince1970: 1_700_000_000)
                let claude = makeTrackedPlan(name: "Claude")
                let report = UsageReport(
                    meters: [UsageMeter(window: .fiveHour, percent: 30, resetsAt: now.addingTimeInterval(3600))],
                    credits: UsageReport.Credits(amount: nil, coversLimits: true)
                )
                let context = try await makeLimitContext(
                    subscriptions: [claude],
                    reports: [.claude: report],
                    limits: .strip
                )
                let section = UsageSectionView(context: context, now: { now }) { _ in }
                let labels = collectLabels(in: section.pointer)
                XCTAssertTrue(labels.contains("5-hour"), "labels: \(labels)")
                XCTAssertTrue(labels.contains("Credits"), "labels: \(labels)")
                XCTAssertTrue(labels.contains("Unlimited"), "labels: \(labels)")
            } catch {
                XCTFail("unexpected error: \(error)")
            }
        }
        wait(for: [expectation], timeout: 5)
    }

    func testUsageSectionReleasesWithoutRetainCycle() throws {
        try MainActor.assumeIsolated {
            guard limitHasDisplay() else { throw XCTSkip("needs a display") }
        }
        let expectation = expectation(description: "lifetime test")
        Task { @MainActor in
            defer { expectation.fulfill() }
            do {
                let now = Date(timeIntervalSince1970: 1_700_000_000)
                let claude = makeTrackedPlan(name: "Claude")
                let codex = makeTrackedPlan(name: "Codex", provider: .chatGPT)
                let context = try await makeLimitContext(
                    subscriptions: [claude, codex],
                    reports: [:],
                    limits: .strip
                )
                weak var weakSection: UsageSectionView?
                do {
                    let section = UsageSectionView(context: context, now: { now }) { _ in }
                    section.setOpenPlan(claude.id)
                    weakSection = section
                    XCTAssertNotNil(weakSection)
                }
                drainMainContext()
                XCTAssertNil(weakSection)
            } catch {
                XCTFail("unexpected error: \(error)")
            }
        }
        wait(for: [expectation], timeout: 5)
    }
}
