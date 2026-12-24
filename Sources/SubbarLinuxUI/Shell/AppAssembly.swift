import Foundation
import SubbarCore
import SubbarLinuxServices
import SubbarState

@MainActor
public func makeAppContext(folder: AppFolder) -> AppContext {
    let secrets = KeyringStore()
    let catalog = AppStoreClient()
    let currency = CurrencyModel()
    let store = SubscriptionStore(
        repository: JSONFileRepository.standard(fallbackCurrency: currency.main), secrets: secrets)
    return AppContext(
        store: store,
        icons: IconLibrary(catalog: catalog, cache: .standard(catalog: catalog)),
        usage: UsageMonitor { $0.source(secrets: secrets) },
        currency: currency,
        themes: ThemeModel(library: ThemeLibrary(stockFolder: folder.themes)),
        updates: UpdateModel(checkout: BuildInfo(appFolder: folder.url)?.checkout))
}
