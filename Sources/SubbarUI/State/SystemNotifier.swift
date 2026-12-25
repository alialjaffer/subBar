import SubbarState
import UserNotifications

public final class SystemNotifier: NSObject, Notifier, UNUserNotificationCenterDelegate {
    public override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    public nonisolated func isAllowed() async -> Bool? {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: return nil
        case .denied: return false
        default: return true
        }
    }

    public nonisolated func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    public nonisolated func send(id: String, title: String, body: String) async -> Bool {
        await add(id: id, title: title, body: body, trigger: nil)
    }

    public let deliversWhenClosed = true

    public nonisolated func schedule(id: String, title: String, body: String, at date: Date) async -> Bool {
        guard date > .now + 1 else { return await send(id: id, title: title, body: body) }
        let moment = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return await add(
            id: id, title: title, body: body, trigger: UNCalendarNotificationTrigger(dateMatching: moment, repeats: false))
    }

    public nonisolated func cancel(id: String) async {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    private nonisolated func add(
        id: String, title: String, body: String, trigger: UNNotificationTrigger?
    ) async -> Bool {
        guard await isAllowed() == true else { return false }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        do {
            try await UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
