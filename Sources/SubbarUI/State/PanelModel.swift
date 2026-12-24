import Observation
import SubbarCore
import SwiftUI

@MainActor
@Observable
final class PanelModel {
    enum Screen: Equatable {
        case overview
        case adding(CalendarDay)
        case editor(Subscription)
        case all
        case statistics
    }

    enum SidePanel {
        case themes, settings
    }

    var screen = Screen.overview {
        didSet { hasUnsavedSubscription = false }
    }
    var hasUnsavedSubscription = false
    private(set) var sidePanel: SidePanel?
    private var overviewHeight: CGFloat = 0
    private var themesHeight: CGFloat = 0

    let overview: OverviewModel
    let themes: ThemeModel

    init(overview: OverviewModel, themes: ThemeModel) {
        self.overview = overview
        self.themes = themes
    }

    var minimumHeight: CGFloat {
        guard screen == .overview else { return overviewHeight }
        return sidePanel == .themes ? themesHeight : 0
    }

    func heightChanged(to height: CGFloat) {
        guard screen == .overview else { return }
        overviewHeight = height
        if sidePanel == .themes { themesHeight = max(themesHeight, height) }
    }

    var closesOnOutsideClick: Bool {
        sidePanel != nil && !themes.hasUnsavedEdits
    }

    func closeSidePanel() {
        themes.cancelEditing()
        sidePanel = nil
    }

    func toggle(_ panel: SidePanel) {
        guard !themes.hasUnsavedEdits else { return }
        let isOpen = sidePanel == panel
        closeSidePanel()
        guard !isOpen else { return }
        themesHeight = overviewHeight
        sidePanel = panel
    }

    func swiped(_ direction: SwipeTracker.Direction) {
        if sidePanel != nil {
            if direction == .left, closesOnOutsideClick { closeSidePanel() }
            return
        }
        switch screen {
        case .overview:
            guard overview.pendingMove == nil else { return }
            overview.show(overview.month.adding(months: direction == .left ? 1 : -1))
        case .all, .statistics:
            if direction == .right { screen = .overview }
        case .adding, .editor:
            if direction == .right, !hasUnsavedSubscription { screen = .overview }
        }
    }

    func windowLostFocus() {
        themes.endPreview()
    }
}
