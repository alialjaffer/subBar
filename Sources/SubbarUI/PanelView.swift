import SubbarCore
import SwiftUI

public struct PanelView: View {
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

    @State private var overview: OverviewModel
    @State private var screen = Screen.overview
    @State private var sidePanel: SidePanel?
    @State private var hasUnsavedSubscription = false
    @State private var overviewHeight: CGFloat = 0
    private let store: SubscriptionStore
    private let icons: IconLibrary
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let themes: ThemeModel
    private let updates: UpdateModel

    public init(
        store: SubscriptionStore,
        icons: IconLibrary,
        usage: UsageMonitor,
        currency: CurrencyModel,
        themes: ThemeModel,
        updates: UpdateModel,
        today: CalendarDay = CalendarDay(.now)
    ) {
        self.store = store
        self.icons = icons
        self.usage = usage
        self.currency = currency
        self.themes = themes
        self.updates = updates
        _overview = State(initialValue: OverviewModel(today: today))
    }

    public var body: some View {
        FittedHeight(minimum: screen == .overview ? 0 : overviewHeight, maximum: maximumHeight) {
            VStack(spacing: 0) {
                if let message = store.errorMessage {
                    ErrorBanner(message: message) { store.errorMessage = nil }
                }
                content
            }
        }
        .frame(width: Metrics.panelSize.width)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
            if screen == .overview { overviewHeight = height }
        }
        .overlay {
            if closesOnOutsideClick {
                Color.clear.contentShape(.rect).onTapGesture(perform: closeSidePanel)
            }
        }
        .padding(.leading, sidePanelWidth)
        .overlay(alignment: .leading) { sidePanelContent }
        .background(PinnedWindow(restingWidth: Metrics.panelSize.width))
        .onSwipe(perform: swiped)
        .onExitCommand { if closesOnOutsideClick { closeSidePanel() } }
        .modifier(ThemedSurface(theme: themes.current, appearance: themes.forcedAppearance))
        .environment(themes)
        .animation(Motion.quick, value: screen)
        .animation(Motion.quick, value: sidePanelWidth)
        .animation(.easeOut(duration: 0.15), value: themes.current?.id)
        .environment(icons)
        .environment(usage)
        .environment(currency)
        .environment(updates)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            Task { await usage.refresh(store.usageAccounts) }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .receive(on: DispatchQueue.main)
        ) { _ in
            overview.dayChanged(to: CalendarDay(.now))
        }
    }

    private var maximumHeight: CGFloat {
        Metrics.panelSize.height + UsageSection.height(for: store.trackedSubscriptions.count)
    }

    private var sidePanelWidth: CGFloat {
        switch sidePanel {
        case nil: 0
        case .settings: SettingsPanel.width
        case .themes: themes.draft == nil ? ThemeSidebar.width : ThemeEditor.width
        }
    }

    @ViewBuilder
    private var sidePanelContent: some View {
        switch sidePanel {
        case nil: EmptyView()
        case .settings:
            SettingsPanel(
                transfer: SubscriptionTransfer(
                    store: store, currency: currency, finder: AppFinder(catalog: icons.catalog)),
                onClose: closeSidePanel)
                .background { SidePanelBackground() }
                .transition(.move(edge: .leading))
        case .themes:
            Group {
                if let draft = themes.draft {
                    ThemeEditor(model: themes, draft: Binding { themes.draft ?? draft } set: { themes.draft = $0 })
                } else {
                    ThemeSidebar(onClose: closeSidePanel)
                }
            }
            .background { SidePanelBackground() }
            .transition(.move(edge: .leading))
        }
    }

    private var closesOnOutsideClick: Bool {
        sidePanel != nil && !themes.hasUnsavedEdits
    }

    private func closeSidePanel() {
        themes.cancelEditing()
        sidePanel = nil
    }

    private func toggle(_ panel: SidePanel) {
        let isOpen = sidePanel == panel
        closeSidePanel()
        if !isOpen { sidePanel = panel }
    }

    private func swiped(_ direction: SwipeTracker.Direction) {
        switch (sidePanel, screen) {
        case (.themes, _), (.settings, _):
            if direction == .left, closesOnOutsideClick { closeSidePanel() }
        case (nil, .overview):
            overview.show(overview.month.adding(months: direction == .left ? 1 : -1))
        case (nil, .all), (nil, .statistics):
            if direction == .right { screen = .overview }
        case (nil, .adding), (nil, .editor):
            if direction == .right, !hasUnsavedSubscription { screen = .overview }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .overview:
            OverviewView(
                store: store, model: overview, navigate: { screen = $0 },
                onToggle: toggle)
                .transition(.opacity)
        case .adding(let day):
            editor(for: nil, on: day)
        case .editor(let subscription):
            editor(for: subscription, on: subscription.firstCharge)
        case .all:
            AllSubscriptionsView(
                subscriptions: store.subscriptions,
                today: overview.today,
                onEdit: { screen = .editor($0) },
                onAdd: { screen = .adding(overview.today) },
                onClose: { screen = .overview })
                .transition(.move(edge: .trailing).combined(with: .opacity))
        case .statistics:
            StatisticsView(
                subscriptions: store.subscriptions,
                today: overview.today,
                onEdit: { screen = .editor($0) },
                onClose: { screen = .overview })
                .transition(.move(edge: .trailing).combined(with: .opacity))
        }
    }

    private func editor(for subscription: Subscription?, on day: CalendarDay) -> some View {
        EditorView(
            subscription: subscription,
            day: day,
            mainCurrency: currency.main,
            onChange: { hasUnsavedSubscription = $0 },
            onSave: { saved, apiKey in
                store.save(saved, apiKey: apiKey)
                screen = .overview
                if let account = saved.usageAccount {
                    Task { await usage.refresh([account], force: true) }
                }
            },
            onDelete: { store.delete($0); screen = .overview },
            onClose: { screen = .overview })
            .transition(.move(edge: .trailing).combined(with: .opacity))
    }
}

private struct SidePanelBackground: View {
    @Environment(\.palette) private var palette

    var body: some View {
        palette.card.overlay(alignment: .trailing) { palette.border.frame(width: 1) }
    }
}
