import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
package final class PanelWindow {
    package let window: Window
    private let context: AppContext
    private let screens: Screens
    private let panel: PanelModel
    private let trayShown: @MainActor () -> Bool
    private let quit: @MainActor () -> Void
    private var column: Box?
    private var swipe = SwipeTracker()
    private var measuredHeight = -1
    private var windowIsVisible = false
    private var dayWatch: Task<Void, Never>?

    package init(
        context: AppContext,
        screens: Screens,
        trayShown: @escaping @MainActor () -> Bool,
        quit: @escaping @MainActor () -> Void
    ) {
        self.context = context
        self.screens = screens
        self.trayShown = trayShown
        self.quit = quit
        panel = PanelModel(overview: OverviewModel(today: CalendarDay(.now)), themes: context.themes)
        window = Window(title: "subBar")
            .accessibleLabel("subBar")
            .css("subbar-window")
            .defaultSize(width: PanelMetrics.width, height: -1)
            .resizable(false)
        _ = window.content(themedRoot(makeRoot()))
        _ = window.onEscape { [weak self] in self?.escape() ?? false }
        _ = window.onFocusChange { [weak self] focused in self?.focusChanged(focused) }
        _ = window.onVisibility { [weak self] visible in self?.visibilityChanged(visible) }
        window.onSignal("realize") { [weak self] in self?.observeLayout() }
        startDayWatch()
    }

    package func present() {
        window.present()
    }

    package func show(_ screen: PanelModel.Screen) {
        panel.screen = screen
        window.present()
    }

    package func toggleSidePanel(_ kind: PanelModel.SidePanel) {
        panel.toggle(kind)
    }

    package func closeSidePanel() {
        panel.closeSidePanel()
    }

    package func addSubscription() {
        show(.adding(panel.overview.today))
    }

    package func toggle() {
        if windowIsVisible {
            window.hide()
        } else {
            window.present()
        }
    }

    private func makeRoot() -> Widget {
        let side = KeyedSection(key: { [weak self] in self?.sideContent }) { [weak self] content in
            content.flatMap { self?.sideWidget($0) }.map { [$0] } ?? []
        }
        return Box(.horizontal, children: [side, mainColumn()]).vexpand()
    }

    private func mainColumn() -> Widget {
        let banner = Live { [weak self] in self?.bannerWidget() ?? Box() }
        let screen = Live { [weak self] in self?.screenWidget() ?? Box() }
        let scroll = ScrollArea(screen, maxHeight: maximumHeight()).ignoresContentWidth().bind { [weak self] area in
            guard let self else { return }
            _ = area.maxHeight(self.maximumHeight())
        }
        let content = Box(.vertical, children: [banner, scroll])
            .onSwipe { [weak self] dx, dy, phase in self?.swiped(dx, dy, phase) }
        column = content
        return Overlay(child: content, overlays: [scrim()])
            .bind { [weak self] widget in
                guard let self else { return }
                let isFitted = self.panel.screen == .overview && self.panel.sidePanel == nil
                let least = isFitted ? 0 : PanelMetrics.height
                _ = widget.sizeRequest(width: PanelMetrics.width, height: max(Int(self.panel.minimumHeight), least))
            }
    }

    private func maximumHeight() -> Int {
        PanelMetrics.maximumHeight(
            trackedCount: context.store.trackedSubscriptions.count,
            layout: context.palette?.style.limits ?? .strip
        )
    }

    private func scrim() -> Widget {
        Live { [weak self] in
            guard let self, self.panel.closesOnOutsideClick else { return Box().visible(false) }
            return Box().expand().onClick { [weak self] in self?.panel.closeSidePanel() }
        }
        .bind { [weak self] widget in widget.visible(self?.panel.closesOnOutsideClick ?? false) }
    }

    private func bannerWidget() -> Widget {
        let store = context.store
        guard let message = store.errorMessage else { return Box() }
        return errorBanner(message: message) { store.errorMessage = nil }
    }

    private struct SideContent: Equatable {
        let panel: PanelModel.SidePanel
        let isEditingTheme: Bool
    }

    private var sideContent: SideContent? {
        panel.sidePanel.map { SideContent(panel: $0, isEditingTheme: context.themes.draft != nil) }
    }

    private func sideWidget(_ side: SideContent) -> Widget {
        let width = SidePanelLayout.width(of: side.panel, isEditingTheme: side.isEditingTheme)
        let route = makeRoute()
        let content: Widget? = switch side.panel {
        case .settings: screens.settings?(route)
        case .themes: screens.themes?(route)
        }
        return sidePanelFrame(width: width, content ?? Box())
    }

    private func screenWidget() -> Widget {
        let screen = panel.screen
        return Untracked { [weak self] in self?.build(screen) ?? Box() }
    }

    private func build(_ screen: PanelModel.Screen) -> Widget {
        let route = makeRoute()
        switch screen {
        case .overview:
            return screens.overview?(route) ?? Box()
        case .adding(let day):
            return screens.editor?(route, nil, day) ?? Box()
        case .detecting(let day):
            return screens.detecting?(route, day) ?? Box()
        case .editor(let subscription):
            return screens.editor?(route, subscription, subscription.firstCharge) ?? Box()
        case .all:
            return screens.all?(route) ?? Box()
        case .statistics:
            return screens.statistics?(route) ?? Box()
        }
    }

    private func makeRoute() -> ScreenRoute {
        ScreenRoute(
            context: context,
            overview: panel.overview,
            today: panel.overview.today,
            show: { [weak self] screen in self?.panel.screen = screen },
            toggleSidePanel: { [weak self] kind in self?.panel.toggle(kind) },
            closeSidePanel: { [weak self] in self?.panel.closeSidePanel() },
            setHasUnsavedSubscription: { [weak self] isUnsaved in self?.panel.hasUnsavedSubscription = isUnsaved },
            quit: quit
        )
    }

    private func swiped(_ dx: Double, _ dy: Double, _ phase: SwipePhase) {
        switch phase {
        case .began:
            swipe.begin()
        case .changed:
            if let direction = swipe.move(x: dx, y: dy) {
                panel.swiped(direction)
            }
        case .ended:
            break
        }
    }

    private func escape() -> Bool {
        if panel.overview.selectedDay != nil {
            panel.overview.clearSelection()
            return true
        }
        guard panel.closesOnOutsideClick else { return false }
        panel.closeSidePanel()
        return true
    }

    private func focusChanged(_ focused: Bool) {
        guard focused else {
            panel.windowLostFocus()
            return
        }
        let usage = context.usage
        let accounts = context.store.usageAccounts
        Task { await usage.refresh(accounts) }
    }

    private func visibilityChanged(_ visible: Bool) {
        windowIsVisible = visible
        guard !visible, CloseAction.afterClose(trayShown: trayShown()) == .quit else { return }
        quit()
    }

    private func observeLayout() {
        guard let surface = gtk_native_get_surface(OpaquePointer(window.pointer)) else { return }
        window.onSignal("layout", on: UnsafeMutableRawPointer(surface)) { [weak self] in self?.measure() }
        measure()
    }

    private func measure() {
        guard let column else { return }
        var minimum: Int32 = 0
        var natural: Int32 = 0
        gtk_widget_measure(column.pointer, GTK_ORIENTATION_VERTICAL, -1, &minimum, &natural, nil, nil)
        let height = Int(natural)
        guard height > 0, height != measuredHeight else { return }
        measuredHeight = height
        panel.heightChanged(to: CGFloat(height))
    }

    private func startDayWatch() {
        dayWatch = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                self?.refreshDay()
            }
        }
    }

    private func refreshDay() {
        let today = CalendarDay(.now)
        if today != panel.overview.today {
            panel.overview.dayChanged(to: today)
        }
    }
}
