import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class SubscriptionStore {
    public private(set) var subscriptions: [Subscription] = []
    var errorMessage: String?

    var trackedSubscriptions: [Subscription] {
        subscriptions.filter { $0.usage != nil }
    }

    private let repository: any SubscriptionRepository

    public init(repository: any SubscriptionRepository) {
        self.repository = repository
        do {
            subscriptions = try repository.load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func save(_ subscription: Subscription) {
        var updated = subscriptions
        if let index = updated.firstIndex(where: { $0.id == subscription.id }) {
            updated[index] = subscription
        } else {
            updated.append(subscription)
        }
        commit(updated)
    }

    func delete(_ id: Subscription.ID) {
        commit(subscriptions.filter { $0.id != id })
    }

    public func addExamples(in month: CalendarMonth) {
        commit(subscriptions + Subscription.examples(in: month))
    }

    var hasExamples: Bool {
        subscriptions.contains(where: \.isExample)
    }

    func removeExamples() {
        commit(subscriptions.filter { !$0.isExample })
    }

    private func commit(_ updated: [Subscription]) {
        do {
            try repository.save(updated)
            subscriptions = updated
            errorMessage = nil
        } catch {
            errorMessage = "Your change was not saved. \(error.localizedDescription)"
        }
    }
}
