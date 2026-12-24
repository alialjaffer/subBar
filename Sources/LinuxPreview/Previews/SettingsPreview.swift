import Foundation
import GtkKit
import SubbarLinuxServices
import SubbarCore
import SubbarLinuxUI
import SubbarState

@MainActor
enum SettingsPreview {
    static func build(_ context: AppContext) -> Widget {
        let defaults = UserDefaults(suiteName: "com.subbar.linux-preview") ?? .standard
        let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-preview-autostart")
        let finder = AppFinder(catalog: PreviewCatalog())
        let screen = SettingsScreen(
            context: context,
            transfer: SubscriptionTransfer(store: context.store, currency: context.currency, finder: finder),
            version: "1.0.0",
            defaults: defaults,
            launchAtLogin: LaunchAtLogin(autostartFolder: folder, executable: folder.appending(path: "subbar")),
            onClose: {},
            onQuit: {})
        return Box(.horizontal, children: [screen])
    }
}
