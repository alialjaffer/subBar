import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
package final class LimitFocus {
    private static let openPause = Duration.milliseconds(80)
    private static let closePause = Duration.milliseconds(140)

    package private(set) var plan: Subscription.ID?
    package private(set) var latest: Subscription.ID?

    @ObservationIgnored private var pointer: Subscription.ID?
    @ObservationIgnored private var pending: Task<Void, Never>?

    package init() {}

    package func pointerMoved(to target: Subscription.ID?) {
        guard target != pointer else { return }
        pointer = target
        if let target { latest = target }
        pending?.cancel()
        guard target != plan else { return }
        pending = Task { [weak self] in
            try? await Task.sleep(for: target == nil ? Self.closePause : Self.openPause)
            guard !Task.isCancelled else { return }
            self?.plan = target
        }
    }
}
