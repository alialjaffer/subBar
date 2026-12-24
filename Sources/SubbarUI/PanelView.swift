import SubbarCore
import SwiftUI

public struct PanelView: View {
    enum Screen: Equatable {
        case overview
        case adding(CalendarDay)
        case editor(Subscription)
        case all
        case settings
    }

    @State private var overview: OverviewModel
    @State private var screen = Screen.overview
    @State private var showsThemes: Bool
    @State private var overviewHeight: CGFloat = 0
    private let store: SubscriptionStore
    private let icons: IconLibrary
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let themes: ThemeModel

    public init(
        store: SubscriptionStore,
        icons: IconLibrary,
        usage: UsageMonitor,
        currency: CurrencyModel,
        themes: ThemeModel,
        today: CalendarDay = CalendarDay(.now),
        showsThemes: Bool = false
    ) {
        self.store = store
        self.icons = icons
        self.usage = usage
        self.currency = currency
        self.themes = themes
        _showsThemes = State(initialValue: showsThemes)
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
        .padding(.leading, sidebarWidth)
        .overlay(alignment: .leading) {
            if showsThemes {
                sidebar.transition(.move(edge: .leading))
            }
        }
        .modifier(ThemedSurface(theme: themes.current, appearance: themes.forcedAppearance))
        .environment(themes)
        .animation(Motion.quick, value: screen)
        .animation(Motion.quick, value: sidebarWidth)
        .animation(.easeOut(duration: 0.15), value: themes.current?.id)
        .environment(icons)
        .environment(usage)
        .environment(currency)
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

    private var sidebarWidth: CGFloat {
        guard showsThemes else { return 0 }
        return themes.draft == nil ? ThemeSidebar.width : ThemeEditor.width
    }

    private var sidebar: some View {
        Group {
            if let draft = themes.draft {
                ThemeEditor(model: themes, draft: Binding { themes.draft ?? draft } set: { themes.draft = $0 })
            } else {
                ThemeSidebar { showsThemes = false }
            }
        }
        .background { SidebarBackground() }
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .overview:
            OverviewView(
                store: store, model: overview, navigate: { screen = $0 },
                onToggleThemes: { showsThemes.toggle() })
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
        case .settings:
            SettingsView { screen = .overview }
                .transition(.move(edge: .trailing).combined(with: .opacity))
        }
    }

    private func editor(for subscription: Subscription?, on day: CalendarDay) -> some View {
        EditorView(
            subscription: subscription,
            day: day,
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
    }
}

private struct SidebarBackground: View {
    @Environment(\.palette) private var palette

    var body: some View {
        palette.card.overlay(alignment: .trailing) { palette.border.frame(width: 1) }
    }
}
