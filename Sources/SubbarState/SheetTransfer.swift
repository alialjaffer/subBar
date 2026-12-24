import Foundation
import SubbarCore

@MainActor
package struct SheetTransfer {
    let store: SubscriptionStore
    let currency: CurrencyModel
    let finder: AppFinder

    package init(store: SubscriptionStore, currency: CurrencyModel, finder: AppFinder) {
        self.store = store
        self.currency = currency
        self.finder = finder
    }

    package func exportData() -> Data {
        SubscriptionSheet.data(for: store.subscriptions)
    }

    package func read(_ data: Data) throws -> SheetImport {
        try SheetImport(data, into: store.subscriptions, currency: currency.main)
    }

    package func hasAnythingToImport(_ sheet: SheetImport) -> Bool {
        sheet.hasChanges || !sheet.lookalikes.isEmpty
    }

    package func summary(for sheet: SheetImport) -> String {
        var lines = [
            (sheet.addedCount, "will be added"), (sheet.updatedCount, "will be changed to match the file"),
            (sheet.unchangedCount, "stay the same"),
        ].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }
        if !sheet.lookalikes.isEmpty {
            lines.append("These look like plans you already have. Check the ones that you want to add as well.")
        }
        return lines.joined(separator: "\n")
    }

    package func plan(for subscription: Subscription) -> String {
        let name = [subscription.name, subscription.badge].compactMap { $0 }.joined(separator: " ")
        let price = currency.format.string(subscription.price, in: subscription.currency)
        return "\(name), \(price) from \(subscription.firstCharge.mediumLabel)"
    }

    package func apply(_ sheet: SheetImport) {
        guard store.apply(sheet) else { return }
        findApps(for: sheet.addedWithoutApp)
    }

    private func findApps(for names: [UUID: String]) {
        Task {
            await finder.find(Set(names.values)) { found in
                await store.setApps(names.compactMapValues { found[$0] })
            }
        }
    }
}
