import Foundation
import GtkKit
import SubbarLinuxStyle
import SubbarState

@MainActor
public final class DesktopNotifier: Notifier {
    private let application: Application
    private var scheduled: [String: Task<Void, Never>] = [:]

    public init(application: Application) {
        self.application = application
        application.setDisplayName("subBar")
    }

    public func isAllowed() async -> Bool? {
        application.notificationsAvailable()
    }

    public func requestPermission() async -> Bool {
        application.notificationsAvailable()
    }

    public func send(id: String, title: String, body: String) async -> Bool {
        application.notify(id: id, title: title, body: body, iconName: IconName.appIconName)
    }

    public let deliversWhenClosed = false

    public func schedule(id: String, title: String, body: String, at date: Date) async -> Bool {
        await cancel(id: id)
        scheduled[id] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(date.timeIntervalSinceNow, 0)))
            guard !Task.isCancelled else { return }
            _ = await self?.send(id: id, title: title, body: body)
            self?.scheduled[id] = nil
        }
        return true
    }

    public func cancel(id: String) async {
        scheduled.removeValue(forKey: id)?.cancel()
    }
}
