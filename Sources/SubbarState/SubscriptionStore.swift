import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class SubscriptionStore {
    public private(set) var subscriptions: [Subscription] = []
    package var errorMessage: String?

    package var trackedSubscriptions: [Subscription] {
        subscriptions.filter { $0.usage != nil }
    }

    package var usageAccounts: Set<UsageAccount> {
        Set(subscriptions.compactMap(\.usageAccount))
    }

    package var currencies: Set<String> {
        Set(subscriptions.map(\.currency))
    }

    package var appIDs: Set<Int> {
        Set(subscriptions.compactMap(\.appID))
    }

    private var hasUnreadFile = false
    private let repository: any SubscriptionRepository
    private let secrets: any SecretStore

    public init(repository: any SubscriptionRepository, secrets: any SecretStore) {
        self.repository = repository
        self.secrets = secrets
        do {
            subscriptions = try repository.load()
        } catch {
            hasUnreadFile = !(error is UnreadableFileError)
            errorMessage = error.localizedDescription
        }
    }

    package func save(_ subscription: Subscription, apiKey: String? = nil, editedFrom original: Subscription? = nil) {
        var updated = subscriptions
        if let index = updated.firstIndex(where: { $0.id == subscription.id }) {
            updated[index] = original.map { subscription.rebased(from: $0, onto: updated[index]) } ?? subscription
        } else {
            updated.append(subscription)
        }
        guard commit(updated) else { return }
        if subscription.usageAccount?.keyID == nil {
            updateSecret { try secrets.delete(subscription.id) }
        } else if let apiKey {
            updateSecret { try secrets.save(apiKey, for: subscription.id) }
        }
    }

    package func save(_ changed: [Subscription]) {
        let ids = Set(changed.map(\.id))
        let known = Set(subscriptions.map(\.id))
        let byID = Dictionary(changed.map { ($0.id, $0) }) { $1 }
        commit(subscriptions.map { ids.contains($0.id) ? byID[$0.id]! : $0 } + changed.filter { !known.contains($0.id) })
    }

    package func togglePaid(_ charge: Charge, today: CalendarDay) {
        guard var subscription = subscriptions.first(where: { $0.id == charge.subscription.id }) else { return }
        subscription.setPaid(!charge.isPaid(today: today), on: charge.day, today: today)
        commit(subscriptions.map { $0.id == subscription.id ? subscription : $0 })
    }

    package var uncategorizedApps: Set<Int> {
        Set(subscriptions.filter { $0.category == nil }.compactMap(\.appID))
    }

    package func fillCategories(from listings: [AppListing]) {
        let genres = Dictionary(listings.map { ($0.id, $0.genre) }) { first, _ in first }
        let updated = subscriptions.map { subscription in
            guard subscription.category == nil else { return subscription }
            var filled = subscription
            filled.category = SubscriptionCategory.suggested(
                name: subscription.name, genre: subscription.appID.flatMap { genres[$0] ?? nil }, usage: subscription.usage)
            return filled
        }
        if updated != subscriptions { commit(updated) }
    }

    @discardableResult
    package func apply(_ sheet: SheetImport) -> Bool {
        commit(sheet.subscriptions)
    }

    package func setApps(_ apps: [UUID: AppListing]) {
        let updated = subscriptions.map { subscription in
            guard let app = apps[subscription.id], subscription.appID == nil else { return subscription }
            var filled = subscription
            filled.appID = app.id
            filled.category = subscription.category ?? SubscriptionCategory.suggested(
                name: subscription.name, genre: app.genre, usage: subscription.usage)
            return filled
        }
        if updated != subscriptions { commit(updated) }
    }

    package func delete(_ id: Subscription.ID) {
        guard commit(subscriptions.filter { $0.id != id }) else { return }
        updateSecret { try secrets.delete(id) }
    }

    public func addExamples(in month: CalendarMonth) {
        commit(subscriptions + Subscription.examples(in: month))
    }

    package var hasExamples: Bool {
        subscriptions.contains { $0.sharesAppWithExample && $0.isExample }
    }

    package func removeExamples() {
        commit(subscriptions.filter { !$0.isExample })
    }

    private func updateSecret(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            errorMessage = "The \(SecretStorage.name) could not be updated. \(error.localizedDescription)"
        }
    }

    @discardableResult
    private func commit(_ updated: [Subscription]) -> Bool {
        guard !hasUnreadFile else {
            readAgain()
            return false
        }
        do {
            try repository.save(updated)
            subscriptions = updated
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Your change was not saved. \(error.localizedDescription)"
            return false
        }
    }

    private func readAgain() {
        do {
            subscriptions = try repository.load()
            hasUnreadFile = false
            errorMessage = "Your subscriptions could be read again. Make your last change once more."
        } catch {
            hasUnreadFile = !(error is UnreadableFileError)
            errorMessage = "Your change was not saved, because your subscriptions cannot be read. \(error.localizedDescription)"
        }
    }
}
