import SubbarCore
import SubbarDesign
import SwiftUI
import WidgetKit

package struct SubbarEntry: TimelineEntry {
    package let date: Date
    let snapshot: WidgetSnapshot?
    let icons: [Int: Data]

    package init(date: Date, snapshot: WidgetSnapshot?, icons: [Int: Data]) {
        self.date = date
        self.snapshot = snapshot
        self.icons = icons
    }

    var today: CalendarDay { CalendarDay(date) }

    func image(for subscription: Subscription, tint: IconTint?) -> NSImage? {
        guard let image = subscription.appID.flatMap({ icons[$0] }).flatMap(NSImage.init(data:)) else { return nil }
        return tint?.apply(to: image) ?? image
    }
}

package struct SubbarProvider: TimelineProvider {
    private static let limitsInterval: TimeInterval = 30 * 60
    private static let tickInterval: TimeInterval = 10 * 60

    private let store: WidgetStore

    package init(store: WidgetStore = .fromExtension) {
        self.store = store
    }

    package func placeholder(in context: Context) -> SubbarEntry {
        SubbarEntry(date: .now, snapshot: nil, icons: [:])
    }

    package func getSnapshot(in context: Context, completion: @escaping (SubbarEntry) -> Void) {
        completion(entry(at: .now))
    }

    package func getTimeline(in context: Context, completion: @escaping (Timeline<SubbarEntry>) -> Void) {
        let now = Date.now
        let refresh = now + Self.limitsInterval
        let midnight = Calendar.current.nextDate(
            after: now, matching: DateComponents(hour: 0), matchingPolicy: .nextTime) ?? refresh
        let current = entry(at: now)
        let ticks = stride(from: Self.tickInterval, to: Self.limitsInterval, by: Self.tickInterval).map { now + $0 }
        let later = (ticks + [midnight].filter { $0 < refresh }).sorted()
        let entries = [current] + later.map {
            SubbarEntry(date: $0, snapshot: current.snapshot, icons: current.icons)
        }
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }

    private func entry(at date: Date) -> SubbarEntry {
        let snapshot = store.load()
        let ids = Set(snapshot?.subscriptions.compactMap(\.appID) ?? [])
        let icons = ids.reduce(into: [Int: Data]()) { $0[$1] = store.icon(for: $1) }
        return SubbarEntry(date: date, snapshot: snapshot, icons: icons)
    }
}
