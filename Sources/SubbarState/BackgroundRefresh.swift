import Foundation
import Observation
import SubbarCore

@MainActor
public final class BackgroundRefresh {
    private let store: SubscriptionStore
    private let currency: CurrencyModel
    private let limits: RestartingTask<Set<UsageAccount>>
    private let rates: RestartingTask<Set<String>>
    private let images: RestartingTask<Set<Int>>
    private let categories: RestartingTask<Set<Int>>

    public init<Image: IconImage>(
        store: SubscriptionStore, icons: IconLibrary<Image>, usage: UsageMonitor, currency: CurrencyModel
    ) {
        self.store = store
        self.currency = currency
        limits = RestartingTask { await usage.keepFresh($0) }
        rates = RestartingTask { await currency.keepFresh(for: $0) }
        images = RestartingTask { ids in
            await RetryPolicy.background.run { await icons.sync(with: ids) }
        }
        var looked: Set<Int> = []
        categories = RestartingTask { ids in
            let new = ids.subtracting(looked)
            guard !new.isEmpty else { return }
            await RetryPolicy.background.run {
                guard let listings = try? await icons.catalog.listings(for: new), !Task.isCancelled else { return false }
                looked.formUnion(new)
                store.fillCategories(from: listings)
                return true
            }
        }
    }

    public func start() {
        let inputs = withObservationTracking {
            (
                accounts: store.usageAccounts, currencies: store.currencies.union([currency.main]),
                apps: store.appIDs, uncategorized: store.uncategorizedApps
            )
        } onChange: { [weak self] in
            Task { @MainActor in self?.start() }
        }
        limits.run(with: inputs.accounts)
        rates.run(with: inputs.currencies)
        images.run(with: inputs.apps)
        categories.run(with: inputs.uncategorized)
    }
}
