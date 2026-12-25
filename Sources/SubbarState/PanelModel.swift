import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
package final class PanelModel {
    package enum Screen: Equatable {
        case overview
        case adding(CalendarDay)
        case detecting(CalendarDay)
        case editor(Subscription)
        case all
        case statistics
    }

    package enum SidePanel {
        case themes, settings
    }

    package var screen = Screen.overview {
        didSet {
            hasUnsavedSubscription = false
            if screen != oldValue { editorHeight = 0 }
        }
    }
    package var hasUnsavedSubscription = false
    package private(set) var sidePanel: SidePanel?
    private var overviewHeight: CGFloat = 0
    private var themesHeight: CGFloat = 0
    private var editorHeight: CGFloat = 0

    package let overview: OverviewModel
    package let themes: ThemeModel

    package init(overview: OverviewModel, themes: ThemeModel) {
        self.overview = overview
        self.themes = themes
    }

    package var minimumHeight: CGFloat {
        guard screen == .overview else { return max(overviewHeight, editorHeight) }
        return sidePanel == .themes ? themesHeight : 0
    }

    package func heightChanged(to height: CGFloat) {
        if isEditing { editorHeight = max(editorHeight, height) }
        guard screen == .overview else { return }
        overviewHeight = height
        if sidePanel == .themes { themesHeight = max(themesHeight, height) }
    }

    private var isEditing: Bool {
        switch screen {
        case .adding, .editor: true
        case .overview, .detecting, .all, .statistics: false
        }
    }

    package var closesOnOutsideClick: Bool {
        sidePanel != nil && !themes.hasUnsavedEdits
    }

    package func closeSidePanel() {
        themes.cancelEditing()
        sidePanel = nil
    }

    package func toggle(_ panel: SidePanel) {
        guard !themes.hasUnsavedEdits else { return }
        let isOpen = sidePanel == panel
        closeSidePanel()
        guard !isOpen else { return }
        themesHeight = overviewHeight
        sidePanel = panel
    }

    package func swiped(_ direction: SwipeTracker.Direction) {
        if sidePanel != nil {
            if direction == .left, closesOnOutsideClick { closeSidePanel() }
            return
        }
        switch screen {
        case .overview:
            guard overview.pendingMove == nil else { return }
            overview.show(overview.month.adding(months: direction == .left ? 1 : -1))
        case .detecting(let day):
            if direction == .right { screen = .adding(day) }
        case .all, .statistics:
            if direction == .right { screen = .overview }
        case .adding, .editor:
            if direction == .right, !hasUnsavedSubscription { screen = .overview }
        }
    }

    package func windowLostFocus() {
        themes.endPreview()
    }
}
