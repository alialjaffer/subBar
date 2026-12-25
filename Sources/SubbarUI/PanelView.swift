import SubbarCore
import SubbarState
import SwiftUI

public struct PanelView: View {
    @State private var panel: PanelModel
    private let store: SubscriptionStore
    private let icons: IconLibrary
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let updates: UpdateModel
    private let alerts: LowLimitAlerts
    private let reminders: ResetReminders

    public init(
        store: SubscriptionStore,
        icons: IconLibrary,
        usage: UsageMonitor,
        currency: CurrencyModel,
        themes: ThemeModel,
        updates: UpdateModel,
        alerts: LowLimitAlerts,
        reminders: ResetReminders,
        today: CalendarDay = CalendarDay(.now)
    ) {
        self.store = store
        self.icons = icons
        self.usage = usage
        self.currency = currency
        self.updates = updates
        self.alerts = alerts
        self.reminders = reminders
        _panel = State(initialValue: PanelModel(overview: OverviewModel(today: today), themes: themes))
    }

    public var body: some View {
        FittedHeight(minimum: panel.minimumHeight, maximum: maximumHeight) {
            VStack(spacing: 0) {
                if let message = store.errorMessage {
                    ErrorBanner(message: message) { store.errorMessage = nil }
                }
                content
            }
        }
        .frame(width: Metrics.panelSize.width)
        .onGeometryChange(for: CGFloat.self, of: \.size.height, action: panel.heightChanged)
        .overlay {
            if panel.closesOnOutsideClick {
                Color.clear.contentShape(.rect).onTapGesture(perform: panel.closeSidePanel)
            }
        }
        .padding(.leading, sidePanelWidth)
        .overlay(alignment: .leading) { sidePanelContent }
        .background(PinnedWindow(restingWidth: Metrics.panelSize.width))
        .onSwipe(perform: panel.swiped)
        .onExitCommand { if panel.closesOnOutsideClick { panel.closeSidePanel() } }
        .modifier(ThemedSurface(theme: themes.current, appearance: themes.forcedAppearance))
        .environment(themes)
        .animation(Motion.quick, value: panel.screen)
        .animation(Motion.quick, value: sidePanelWidth)
        .animation(.easeOut(duration: 0.15), value: themes.current?.id)
        .environment(icons)
        .environment(usage)
        .environment(currency)
        .environment(updates)
        .environment(alerts)
        .environment(reminders)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            Task { await usage.refresh(store.usageAccounts) }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            panel.windowLostFocus()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .receive(on: DispatchQueue.main)
        ) { _ in
            panel.overview.dayChanged(to: CalendarDay(.now))
        }
    }

    private var themes: ThemeModel { panel.themes }

    private var maximumHeight: CGFloat {
        Metrics.panelSize.height + UsageSection.height(
            for: store.trackedSubscriptions.count, layout: (themes.current?.style ?? ThemeStyle()).limits)
    }

    private var sidePanelWidth: CGFloat {
        switch panel.sidePanel {
        case nil: 0
        case .settings: SettingsPanel.width
        case .themes: themes.draft == nil ? ThemeSidebar.width : ThemeEditor.width
        }
    }

    @ViewBuilder
    private var sidePanelContent: some View {
        switch panel.sidePanel {
        case nil: EmptyView()
        case .settings:
            SettingsPanel(
                transfer: SubscriptionTransfer(
                    store: store, currency: currency, finder: AppFinder(catalog: icons.catalog)),
                onClose: panel.closeSidePanel)
                .background { SidePanelBackground() }
                .transition(.move(edge: .leading))
        case .themes:
            Group {
                if let draft = themes.draft {
                    ThemeEditor(model: themes, draft: Binding { themes.draft ?? draft } set: { themes.draft = $0 })
                } else {
                    ThemeSidebar(onClose: panel.closeSidePanel)
                }
            }
            .background { SidePanelBackground() }
            .transition(.move(edge: .leading))
        }
    }

    @ViewBuilder
    private var content: some View {
        switch panel.screen {
        case .overview:
            OverviewView(
                store: store, model: panel.overview, navigate: { panel.screen = $0 },
                onToggle: panel.toggle)
                .transition(.opacity)
        case .adding(let day):
            editor(for: nil, on: day)
        case .detecting(let day):
            DetectedAccountsView(
                accounts: detectedAccounts, today: panel.overview.today,
                onAdded: { panel.screen = .overview }, onClose: { panel.screen = .adding(day) })
                .transition(.move(edge: .trailing).combined(with: .opacity))
        case .editor(let subscription):
            editor(for: subscription, on: subscription.firstCharge)
        case .all:
            AllSubscriptionsView(
                subscriptions: store.subscriptions.filter(\.hasCharges),
                today: panel.overview.today,
                onEdit: { panel.screen = .editor($0) },
                onAdd: { panel.screen = .adding(panel.overview.today) },
                onClose: { panel.screen = .overview })
                .transition(.move(edge: .trailing).combined(with: .opacity))
        case .statistics:
            StatisticsView(
                subscriptions: store.subscriptions,
                today: panel.overview.today,
                onEdit: { panel.screen = .editor($0) },
                onClose: { panel.screen = .overview })
                .transition(.move(edge: .trailing).combined(with: .opacity))
        }
    }

    private var detectedAccounts: DetectedAccounts {
        DetectedAccounts(
            store: store, currency: currency.main, search: AccountSearch(secrets: KeychainStore()),
            connect: { try ClaudeCodeInstall(location: $0).connect(bundledHelper: ClaudeHelper.bundled) })
    }

    private func editor(for subscription: Subscription?, on day: CalendarDay) -> some View {
        EditorView(
            subscription: subscription,
            day: day,
            mainCurrency: currency.main,
            onChange: { panel.hasUnsavedSubscription = $0 },
            onSave: { saved, apiKey in
                store.save(saved, apiKey: apiKey, editedFrom: subscription)
                panel.screen = .overview
                if saved.warnBelow != nil { Task { await alerts.requestPermission() } }
                if let account = saved.usageAccount {
                    Task { await usage.refresh([account], force: true) }
                }
            },
            onDelete: { store.delete($0); panel.screen = .overview },
            onDetect: { panel.screen = .detecting(day) },
            onClose: { panel.screen = .overview })
            .transition(.move(edge: .trailing).combined(with: .opacity))
    }
}

private struct SidePanelBackground: View {
    @Environment(\.palette) private var palette

    var body: some View {
        palette.card.overlay(alignment: .trailing) { palette.border.frame(width: 1) }
    }
}
