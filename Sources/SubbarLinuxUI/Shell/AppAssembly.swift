import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
import SubbarState

@MainActor
public func makeAppContext(
    folder: AppFolder,
    application: Application,
    notifier: (any Notifier)? = nil
) -> AppContext {
    let secrets = KeyringStore()
    let catalog = AppStoreClient()
    let currency = CurrencyModel()
    let store = SubscriptionStore(
        repository: JSONFileRepository.standard(fallbackCurrency: currency.main), secrets: secrets)
    let usage = UsageMonitor { $0.source(secrets: secrets) }
    let notifier = notifier ?? DesktopNotifier(application: application)
    let alerts = LowLimitAlerts(store: store, usage: usage, currency: currency, notifier: notifier)
    return AppContext(
        store: store,
        icons: IconLibrary(catalog: catalog, cache: .standard(catalog: catalog)),
        usage: usage,
        currency: currency,
        themes: ThemeModel(library: ThemeLibrary(stockFolder: folder.themes)),
        updates: UpdateModel(checkout: BuildInfo(appFolder: folder.url)?.checkout),
        alerts: alerts,
        reminders: ResetReminders(store: store, usage: usage, notifier: notifier))
}
