import SubbarCore
import SwiftUI

public struct PanelView: View {
    enum Screen: Equatable {
        case overview
        case editor(Subscription?)
        case all
        case settings
    }

    @State private var overview: OverviewModel
    @State private var screen = Screen.overview
    private let store: SubscriptionStore
    private let icons: IconLibrary
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let themes: ThemeModel
    @AppStorage(PreferenceKey.showsUpcoming) private var showsUpcoming = PreferenceDefault.showsUpcoming

    public init(
        store: SubscriptionStore,
        icons: IconLibrary,
        usage: UsageMonitor,
        currency: CurrencyModel,
        themes: ThemeModel,
        today: CalendarDay = CalendarDay(.now)
    ) {
        self.store = store
        self.icons = icons
        self.usage = usage
        self.currency = currency
        self.themes = themes
        _overview = State(initialValue: OverviewModel(today: today))
    }

    public var body: some View {
        VStack(spacing: 0) {
            if let message = store.errorMessage {
                ErrorBanner(message: message) { store.errorMessage = nil }
            }
            content
        }
        .frame(width: Layout.panelSize.width, height: height)
        .modifier(ThemedSurface(theme: themes.current))
        .environment(themes)
        .animation(.snappy(duration: 0.25), value: screen)
        .environment(icons)
        .environment(usage)
        .environment(currency)
        .task(id: currencies) { await currency.keepFresh(for: currencies) }
        .task(id: accounts) { await usage.keepFresh(accounts) }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            Task { await usage.refresh(accounts) }
        }
        .task(id: appIDs) { await icons.sync(with: appIDs) }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .receive(on: DispatchQueue.main)
        ) { _ in
            overview.dayChanged(to: CalendarDay(.now))
        }
    }

    private var accounts: Set<UsageAccount> {
        Set(store.trackedSubscriptions.compactMap(\.usageAccount))
    }

    private var currencies: Set<String> {
        Set(store.subscriptions.map(\.currency) + [currency.main])
    }

    private var height: CGFloat? {
        if screen == .overview, !showsUpcoming { return nil }
        return Layout.panelSize.height + UsageSection.height(for: store.trackedSubscriptions.count)
    }

    private var appIDs: Set<Int> {
        Set(store.subscriptions.compactMap(\.appID))
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .overview:
            OverviewView(store: store, model: overview) { screen = $0 }
                .transition(.opacity)
        case .editor(let subscription):
            EditorView(
                subscription: subscription,
                today: overview.today,
                mainCurrency: currency.main,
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
        case .all:
            AllSubscriptionsView(
                subscriptions: store.subscriptions,
                onEdit: { screen = .editor($0) },
                onAdd: { screen = .editor(nil) },
                onClose: { screen = .overview })
                .transition(.move(edge: .trailing).combined(with: .opacity))
        case .settings:
            SettingsView { screen = .overview }
                .transition(.move(edge: .trailing).combined(with: .opacity))
        }
    }
}
