import Foundation
import Observation
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
@Observable
public final class AppContext {
    public let store: SubscriptionStore
    public let icons: IconLibrary<PixelIcon>
    public let usage: UsageMonitor
    public let currency: CurrencyModel
    public let themes: ThemeModel
    public let updates: UpdateModel
    public let alerts: LowLimitAlerts
    public let reminders: ResetReminders
    public let preferences: SettingsPreferences
    public var prefersDark = false

    public init(
        store: SubscriptionStore,
        icons: IconLibrary<PixelIcon>,
        usage: UsageMonitor,
        currency: CurrencyModel,
        themes: ThemeModel,
        updates: UpdateModel,
        alerts: LowLimitAlerts? = nil,
        reminders: ResetReminders? = nil,
        preferences: SettingsPreferences? = nil
    ) {
        self.preferences = preferences ?? SettingsPreferences()
        self.store = store
        self.icons = icons
        self.usage = usage
        self.currency = currency
        self.themes = themes
        self.updates = updates
        self.alerts = alerts ?? LowLimitAlerts(
            store: store, usage: usage, currency: currency, notifier: UnavailableNotifier())
        self.reminders = reminders ?? ResetReminders(store: store, usage: usage, notifier: UnavailableNotifier())
    }

    public var appearance: Theme.Appearance {
        ThemeAppearance.resolve(forced: themes.forcedAppearance, prefersDark: prefersDark)
    }

    public var palette: LinuxPalette? {
        themes.current.map { LinuxPalette(theme: $0, appearance: appearance) }
    }

    var iconTint: IconTint? {
        guard preferences.iconsFollowTheme else { return nil }
        return palette.map { IconTint(shadow: $0.iconTintShadow, highlight: $0.iconTintHighlight) }
    }
}

private struct UnavailableNotifier: Notifier {
    func isAllowed() async -> Bool? { nil }
    func requestPermission() async -> Bool { false }
    func send(id: String, title: String, body: String) async -> Bool { false }
    let deliversWhenClosed = false
    func schedule(id: String, title: String, body: String, at date: Date) async -> Bool { false }
    func cancel(id: String) async {}
}
