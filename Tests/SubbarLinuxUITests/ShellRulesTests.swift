import Foundation
import SubbarCore
import SubbarLinuxServices
import SubbarLinuxStyle
import SubbarLinuxUI
import SubbarState
import Testing

@Suite("Shell rules")
struct ShellRulesTests {
    @Test func forcedAppearanceWinsOverSystem() {
        #expect(ThemeAppearance.resolve(forced: .light, prefersDark: true) == .light)
        #expect(ThemeAppearance.resolve(forced: nil, prefersDark: true) == .dark)
        #expect(ThemeAppearance.resolve(forced: nil, prefersDark: false) == .light)
    }

    @Test func listPanelHeightGrowsWithTrackedRowsUpToThree() {
        #expect(PanelMetrics.usageHeight(for: 0, layout: .list) == 0)
        #expect(PanelMetrics.usageHeight(for: 1, layout: .list) == 72)
        #expect(PanelMetrics.usageHeight(for: 5, layout: .list) == 164)
        #expect(PanelMetrics.maximumHeight(trackedCount: 0, layout: .list) == 690)
        #expect(PanelMetrics.maximumHeight(trackedCount: 5, layout: .list) == 854)
    }

    @Test func stripPanelHeightFitsItsRows() {
        #expect(PanelMetrics.usageHeight(for: 0, layout: .strip) == 0)
        #expect(PanelMetrics.usageHeight(for: 1, layout: .strip) == 104)
        #expect(PanelMetrics.usageHeight(for: 5, layout: .strip) == 104)
        #expect(PanelMetrics.usageHeight(for: 6, layout: .strip) == 182)
        #expect(PanelMetrics.maximumHeight(trackedCount: 1, layout: .strip) == 794)
    }

    @Test func sidePanelWidthFollowsThePanel() {
        #expect(SidePanelLayout.width(of: nil, isEditingTheme: false) == 0)
        #expect(SidePanelLayout.width(of: .settings, isEditingTheme: true) == 212)
        #expect(SidePanelLayout.width(of: .themes, isEditingTheme: false) == 156)
        #expect(SidePanelLayout.width(of: .themes, isEditingTheme: true) == 248)
    }

    @Test func closingHidesOnlyWhenTheTrayIsShown() {
        #expect(CloseAction.afterClose(trayShown: true) == .hide)
        #expect(CloseAction.afterClose(trayShown: false) == .quit)
    }

    @Test func trayFolderHoldsTheTrayIconItself() {
        let root = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let icon = AppFolder(url: root).trayIcons.appending(path: IconName.tray.fileName)
        #expect(FileManager.default.fileExists(atPath: icon.path))
    }

    @Test func backgroundFlagKeepsTheWindowHidden() {
        #expect(StartupPolicy.isBackground(["subbar", "--background"]))
        #expect(!StartupPolicy.isBackground(["subbar"]))
        #expect(StartupPolicy.showsWindowAtStart(background: false))
        #expect(!StartupPolicy.showsWindowAtStart(background: true))
    }

    @Test func backgroundWindowAppearsOnlyWithoutTray() {
        #expect(!StartupPolicy.showsWindowAfterWait(trayShown: true))
        #expect(StartupPolicy.showsWindowAfterWait(trayShown: false))
    }

    @Test func trayMenuOffersOpenAddAndQuit() {
        #expect(TrayCommand.allCases.map(\.title) == ["Open subBar", "Add subscription", "Quit"])
    }
}

@Suite("Shared rules")
struct SharedRulesTests {
    @Test func tileColorIsStableAndInRange() {
        let first = TileStyle.colorIndex(for: "Netflix")
        #expect(first == TileStyle.colorIndex(for: "Netflix"))
        #expect((0..<6).contains(first))
        #expect(TileStyle.initial(for: "  spotify") == "S")
    }

    @Test func paidMotionStartsAndEndsAtRest() {
        for paid in [true, false] {
            let start = PaidMotion.pose(at: 0, paid: paid)
            let end = PaidMotion.pose(at: 1, paid: paid)
            #expect(start.angle == 0 && start.scale == 1)
            #expect(abs(end.angle) < 1e-9 && abs(end.scale - 1) < 1e-9)
        }
    }

    @Test func paidMotionTiltsAndPopsWhenPaid() {
        let middle = PaidMotion.pose(at: 0.25, paid: true)
        #expect(middle.angle < 0)
        #expect(middle.scale > 1)
        #expect(PaidMotion.pose(at: 0.25, paid: false).scale < 1)
    }

    @Test func pixelIconRejectsWrongByteCount() {
        #expect(PixelIcon(width: 2, height: 2, rgba: Data(count: 15)) == nil)
        #expect(PixelIcon(width: 2, height: 2, rgba: Data(count: 16)) != nil)
    }
}
