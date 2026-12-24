import GtkKit
import SubbarLinuxUI

@MainActor
enum MessagesPreview {
    static func build(_ context: AppContext) -> Widget {
        Box(.vertical, spacing: 12, children: [
            errorBanner(message: "Claude usage could not be read. Sign in again.") {},
            PassingMessage(text: "Subscriptions imported: 4") {},
        ])
        .margin(16)
    }
}
