import Foundation
import Observation
import SubbarCore
import SubbarState
import WidgetKit

@MainActor
public final class WidgetPublisher {
    private static let settleTime = Duration.seconds(1)
    private static let usageReloadGap: TimeInterval = 15 * 60

    private let store: SubscriptionStore
    private let usage: UsageMonitor
    private let currency: CurrencyModel
    private let themes: ThemeModel
    private let destination: WidgetStore
    private let defaults: UserDefaults
    private var published: WidgetSnapshot?
    private var lastUsageReload = Date.distantPast
    private var pending: Task<Void, Never>?
    private var settingsObserver: (any NSObjectProtocol)?

    public init(
        store: SubscriptionStore, usage: UsageMonitor, currency: CurrencyModel, themes: ThemeModel,
        destination: WidgetStore = WidgetStore(), defaults: UserDefaults = .standard
    ) {
        self.store = store
        self.usage = usage
        self.currency = currency
        self.themes = themes
        self.destination = destination
        self.defaults = defaults
    }

    public func start() {
        settingsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: defaults, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.schedule() }
        }
        publish()
    }

    private func schedule() {
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: Self.settleTime)
            guard !Task.isCancelled else { return }
            self?.publish()
        }
    }

    private func publish() {
        let snapshot = withObservationTracking {
            makeSnapshot()
        } onChange: { [weak self] in
            Task { @MainActor in self?.schedule() }
        }
        guard let snapshot, snapshot != published else { return }
        guard (try? destination.save(snapshot)) != nil else { return }
        reload(for: snapshot, after: published)
        published = snapshot
    }

    private func reload(for snapshot: WidgetSnapshot, after previous: WidgetSnapshot?) {
        let onlyUsageChanged = previous.map { snapshot.differsOnlyInUsage(from: $0) } ?? false
        if !onlyUsageChanged {
            WidgetCenter.shared.reloadAllTimelines()
        } else if Date.now.timeIntervalSince(lastUsageReload) >= Self.usageReloadGap {
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.limits)
        } else {
            return
        }
        lastUsageReload = .now
    }

    private func makeSnapshot() -> WidgetSnapshot? {
        guard let theme = themes.selected else { return nil }
        return WidgetSnapshot(
            subscriptions: store.subscriptions,
            mainCurrency: currency.main,
            rates: currency.rates,
            firstWeekday: defaults.object(forKey: PreferenceKey.firstWeekday) as? Int ?? PreferenceDefault.firstWeekday,
            theme: theme,
            iconsFollowTheme: defaults.bool(forKey: PreferenceKey.iconsFollowTheme),
            usage: store.trackedSubscriptions.compactMap { subscription in
                guard let account = subscription.usageAccount, case .report(let report) = usage.readings[account]
                else { return nil }
                return WidgetSnapshot.Usage(subscriptionID: subscription.id, report: report)
            })
    }
}

extension WidgetSnapshot {
    fileprivate func differsOnlyInUsage(from other: WidgetSnapshot) -> Bool {
        subscriptions == other.subscriptions && mainCurrency == other.mainCurrency && rates == other.rates
            && firstWeekday == other.firstWeekday && light == other.light && dark == other.dark
            && style == other.style && iconsFollowTheme == other.iconsFollowTheme
    }
}
