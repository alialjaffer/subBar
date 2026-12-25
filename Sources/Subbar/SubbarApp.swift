import Foundation
import SubbarCore
import SubbarState
import SubbarUI
import SwiftUI

@main
struct SubbarApp: App {
    private let store: SubscriptionStore
    private let icons: SubbarUI.IconLibrary
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let themes: ThemeModel
    private let refresh: BackgroundRefresh
    private let widgets: WidgetPublisher
    private let updates: UpdateModel
    private let alerts: LowLimitAlerts
    private let reminders: ResetReminders

    init() {
        let secrets = KeychainStore()
        let catalog = AppStoreClient()
        currency = CurrencyModel()
        store = SubscriptionStore(
            repository: JSONFileRepository.standard(fallbackCurrency: currency.main), secrets: secrets)
        icons = SubbarUI.IconLibrary(catalog: catalog, cache: .standard(catalog: catalog))
        usage = UsageMonitor { $0.source(secrets: secrets) }
        themes = ThemeModel(library: .bundled)
        refresh = BackgroundRefresh(store: store, icons: icons, usage: usage, currency: currency)
        widgets = WidgetPublisher(store: store, usage: usage, currency: currency, themes: themes)
        updates = UpdateModel(checkout: SourceCheckout(info: Bundle.main.infoDictionary ?? [:]))
        let notifier = SystemNotifier()
        alerts = LowLimitAlerts(store: store, usage: usage, currency: currency, notifier: notifier)
        reminders = ResetReminders(store: store, usage: usage, notifier: notifier)
        ClaudeHelper.updateInstalledCopy()
        refresh.start()
        widgets.start()
        updates.start()
        alerts.start()
        reminders.start()
    }

    var body: some Scene {
        MenuBarExtra {
            PanelView(
                store: store, icons: icons, usage: usage, currency: currency, themes: themes, updates: updates,
                alerts: alerts, reminders: reminders)
        } label: {
            Image(nsImage: MenuBarIcon.periscope)
        }
        .menuBarExtraStyle(.window)
    }
}
