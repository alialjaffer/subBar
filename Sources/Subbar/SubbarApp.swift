import SubbarCore
import SubbarUI
import SwiftUI

@main
struct SubbarApp: App {
    private let store: SubscriptionStore
    private let icons: IconLibrary
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let themes: ThemeModel
    private let refresh: BackgroundRefresh
    private let widgets: WidgetPublisher
    private let updates = UpdateModel()

    init() {
        let secrets = KeychainStore()
        let catalog = AppStoreClient()
        currency = CurrencyModel()
        store = SubscriptionStore(
            repository: JSONFileRepository.standard(fallbackCurrency: currency.main), secrets: secrets)
        icons = IconLibrary(catalog: catalog, cache: .standard(catalog: catalog))
        usage = UsageMonitor { $0.source(secrets: secrets) }
        themes = ThemeModel()
        refresh = BackgroundRefresh(store: store, icons: icons, usage: usage, currency: currency)
        widgets = WidgetPublisher(store: store, usage: usage, currency: currency, themes: themes)
        ClaudeHelper.updateInstalledCopy()
        refresh.start()
        widgets.start()
        updates.start()
    }

    var body: some Scene {
        MenuBarExtra("Subbar", systemImage: "calendar.badge.clock") {
            PanelView(
                store: store, icons: icons, usage: usage, currency: currency, themes: themes, updates: updates)
        }
        .menuBarExtraStyle(.window)
    }
}
