import Foundation
import SubbarCore
import Testing
@testable import SubbarState

@MainActor @Suite struct PanelModelTests {
    private let themes = ThemeModel(
        library: ThemeLibrary(stockFolder: stockThemes, customFolder: scratchFolder()), defaults: scratchDefaults())
    private let panel: PanelModel

    init() {
        panel = PanelModel(overview: OverviewModel(today: testDay), themes: themes)
    }

    @Test func aShorterThemeNeverShrinksThePanelWhileThemesAreOpen() {
        panel.heightChanged(to: 480)
        #expect(panel.minimumHeight == 0)
        panel.toggle(.themes)
        #expect(panel.minimumHeight == 480)
        panel.heightChanged(to: 480)
        #expect(panel.minimumHeight == 480)
        panel.heightChanged(to: 600)
        panel.heightChanged(to: 500)
        #expect(panel.minimumHeight == 600)
        panel.closeSidePanel()
        #expect(panel.minimumHeight == 0)
        panel.heightChanged(to: 330)
        panel.toggle(.themes)
        #expect(panel.minimumHeight == 330)
    }

    @Test func switchingTheKindNeverShrinksTheEditor() {
        panel.heightChanged(to: 480)
        panel.screen = .adding(testDay)
        panel.heightChanged(to: 620)
        panel.heightChanged(to: 500)
        #expect(panel.minimumHeight == 620)
        panel.screen = .overview
        #expect(panel.minimumHeight == 0)
        panel.heightChanged(to: 480)
        panel.screen = .adding(testDay)
        #expect(panel.minimumHeight == 480)
    }

    @Test func unsavedThemeEditsSurviveEveryWayOut() throws {
        panel.toggle(.themes)
        themes.startEditing(try #require(themes.selected), in: .light)
        themes.draft?.content.name = "Changed"
        panel.toggle(.settings)
        panel.toggle(.themes)
        panel.swiped(.left)
        #expect(!panel.closesOnOutsideClick)
        #expect(panel.sidePanel == .themes)
        #expect(themes.draft?.content.name == "Changed")
        themes.cancelEditing()
        panel.toggle(.settings)
        #expect(panel.sidePanel == .settings)
    }

    @Test func aSwipeDoesNotChangeTheMonthUnderAQuestion() throws {
        let item = plan()
        let charge = try #require([item].charges(in: testDay.calendarMonth).first)
        #expect(panel.overview.proposeMove(of: ChargeDrag(charge), to: testDay, in: [item]))
        panel.swiped(.left)
        #expect(panel.overview.month == testDay.calendarMonth)
        panel.overview.finishMove()
        panel.swiped(.left)
        #expect(panel.overview.month != testDay.calendarMonth)
    }

    @Test func anUnsavedSubscriptionIsNotSwipedAway() {
        panel.screen = .adding(testDay)
        panel.hasUnsavedSubscription = true
        panel.swiped(.right)
        #expect(panel.screen == .adding(testDay))
        panel.screen = .all
        #expect(!panel.hasUnsavedSubscription)
        panel.swiped(.right)
        #expect(panel.screen == .overview)
    }

    @Test func aPreviewEndsWithTheWindowsFocus() async throws {
        let other = try #require(themes.themes.last)
        themes.hoverChanged(over: other, isInside: true)
        for _ in 0..<100 where themes.current != other { try await Task.sleep(for: .milliseconds(50)) }
        #expect(themes.current == other)
        panel.windowLostFocus()
        #expect(themes.current == themes.selected)
    }
}
