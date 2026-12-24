import SubbarCore
import SubbarUI
import SwiftUI

@main
struct SubbarApp: App {
    @State private var store: SubscriptionStore
    @State private var currency: CurrencyModel
    @State private var usage: UsageMonitor
    @State private var icons: IconLibrary
    @State private var themes = ThemeModel()

    init() {
        let currency = CurrencyModel()
        let catalog = AppStoreClient()
        let secrets = KeychainStore()
        _currency = State(initialValue: currency)
        _store = State(
            initialValue: SubscriptionStore(
                repository: JSONFileRepository.standard(fallbackCurrency: currency.main), secrets: secrets))
        _usage = State(initialValue: UsageMonitor { $0.source(secrets: secrets) })
        _icons = State(initialValue: IconLibrary(catalog: catalog, cache: .standard(catalog: catalog)))
        ClaudeHelper.updateInstalledCopy()
    }

    var body: some Scene {
        MenuBarExtra("Subbar", systemImage: "calendar.badge.clock") {
            PanelView(store: store, icons: icons, usage: usage, currency: currency, themes: themes)
        }
        .menuBarExtraStyle(.window)
    }
}
