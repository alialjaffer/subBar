import Foundation
import SubbarLinuxStyle
import SubbarTray

@MainActor
package final class TrayController {
    private let icon: TrayIcon

    package init(
        iconFolder: URL,
        open: @escaping @MainActor () -> Void,
        addSubscription: @escaping @MainActor () -> Void,
        quit: @escaping @MainActor () -> Void
    ) {
        let menu = TrayMenu(items: [
            TrayMenuItem(label: TrayCommand.open.title, action: open),
            TrayMenuItem(label: TrayCommand.addSubscription.title, action: addSubscription),
            .separator(),
            TrayMenuItem(label: TrayCommand.quit.title, action: quit),
        ])
        icon = TrayIcon(
            id: "com.subbar.app",
            title: "subBar",
            iconName: IconName.tray.resourceName,
            iconThemePath: iconFolder.path,
            menu: menu,
            onActivate: { _, _, _ in open() })
    }

    package var isShown: Bool { icon.isShown }
}
