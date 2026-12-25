import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
package final class DetectedAccounts {
    package struct Row: Identifiable, Equatable {
        package let found: FoundAccount
        package let isTracked: Bool
        package var isSelected: Bool

        package var id: String { found.id }
        package var canAdd: Bool {
            guard !isTracked else { return false }
            if case .problem = found.status { return false }
            return true
        }
        package var note: String? {
            if isTracked { return "Added" }
            return switch found.status {
            case .ready: nil
            case .needsConnection: "Will connect"
            case .problem(let text): text
            }
        }
    }

    package private(set) var rows: [Row]?
    package private(set) var message: String?

    private let store: SubscriptionStore
    private let currency: String
    private let search: AccountSearch
    private let connect: (String?) throws -> Void

    package init(
        store: SubscriptionStore, currency: String, search: AccountSearch,
        connect: @escaping (String?) throws -> Void
    ) {
        self.store = store
        self.currency = currency
        self.search = search
        self.connect = connect
    }

    package var selectedCount: Int { rows?.count(where: \.isSelected) ?? 0 }

    package func start() async {
        guard rows == nil else { return }
        let found = await search.run()
        guard !Task.isCancelled else { return }
        rows = found.map(row)
    }

    package func toggle(_ id: Row.ID) {
        guard let index = rows?.firstIndex(where: { $0.id == id }), rows?[index].canAdd == true else { return }
        rows?[index].isSelected.toggle()
    }

    package func look(in folder: URL) async {
        message = nil
        guard let found = await search.look(in: folder) else {
            message = "There is no Claude Code or Codex account in \(folder.lastPathComponent)."
            return
        }
        var updated = rows ?? []
        updated.removeAll { $0.id == found.id }
        rows = updated + [row(found)]
    }

    package func addSelected(on today: CalendarDay) -> Bool {
        message = nil
        let chosen = (rows ?? []).filter(\.isSelected).map(\.found)
        var added: [Subscription] = []
        for found in chosen where connected(found) {
            let isOnlyOne = chosen.count { $0.provider == found.provider } == 1
            added.append(isOnlyOne ? linked(found) ?? new(found, on: today) : new(found, on: today))
        }
        if !added.isEmpty { store.save(added) }
        return message == nil && store.errorMessage == nil
    }

    private func row(_ found: FoundAccount) -> Row {
        var row = Row(found: found, isTracked: found.isTracked(by: store.usageAccounts), isSelected: false)
        row.isSelected = row.canAdd
        return row
    }

    private func connected(_ found: FoundAccount) -> Bool {
        guard found.status == .needsConnection else { return true }
        do {
            try connect(found.account.location)
            return true
        } catch {
            message = error.localizedDescription
            return false
        }
    }

    private func linked(_ found: FoundAccount) -> Subscription? {
        let matches = store.subscriptions.filter { $0.usage == nil && UsageProvider.matching($0.name) == found.provider }
        guard matches.count == 1, var subscription = matches.first else { return nil }
        subscription.usage = found.provider
        subscription.toolLocation = found.account.location
        subscription.signIn = found.account.signIn
        return subscription
    }

    private func new(_ found: FoundAccount, on day: CalendarDay) -> Subscription {
        let profile = found.provider.profile
        var subscription = Subscription(
            name: profile.planName, badge: found.badge, price: 0, currency: currency, cycle: .monthly, firstCharge: day,
            appID: profile.appID, usage: found.provider, toolLocation: found.account.location,
            signIn: found.account.signIn)
        subscription.hasCharges = false
        subscription.category = .ai
        return subscription
    }
}
