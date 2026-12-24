import Foundation
import Observation

@MainActor
public final class BackgroundRefresh {
    private let store: SubscriptionStore
    private let icons: IconLibrary
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private var tasks: [Task<Void, Never>] = []

    public init(store: SubscriptionStore, icons: IconLibrary, usage: UsageMonitor, currency: CurrencyModel) {
        self.store = store
        self.icons = icons
        self.usage = usage
        self.currency = currency
    }

    public func start() {
        tasks.forEach { $0.cancel() }
        let inputs = withObservationTracking {
            (accounts: store.usageAccounts, currencies: store.currencies.union([currency.main]), apps: store.appIDs)
        } onChange: { [weak self] in
            Task { @MainActor in self?.start() }
        }
        tasks = [
            Task { [usage] in await usage.keepFresh(inputs.accounts) },
            Task { [currency] in await currency.keepFresh(for: inputs.currencies) },
            Task { [icons] in await icons.sync(with: inputs.apps) },
        ]
    }
}
