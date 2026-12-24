import GtkKit
import SubbarLinuxStyle
import SubbarState

@MainActor
public final class DesktopNotifier: Notifier {
    private let application: Application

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
}
