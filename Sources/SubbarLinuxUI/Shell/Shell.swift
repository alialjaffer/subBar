import Foundation
import GtkKit
import SubbarLinuxServices
import SubbarState

@MainActor
package final class Shell {
    private let application: Application
    private let folder: AppFolder
    private let screens: Screens
    private let context: AppContext
    private let refresh: BackgroundRefresh
    private var panel: PanelWindow?
    private var tray: TrayController?
    private var theme: ThemeApplier?

    package init(application: Application, folder: AppFolder, screens: Screens) {
        let context = makeAppContext(folder: folder, application: application)
        self.application = application
        self.folder = folder
        self.screens = screens
        self.context = context
        refresh = BackgroundRefresh(
            store: context.store, icons: context.icons, usage: context.usage, currency: context.currency)
        refresh.start()
        context.alerts.start()
        context.reminders.start()
        context.updates.start()
        ClaudeHelperLocation(appFolder: folder.url).updateInstalledCopy()
    }

    package func activate(startsInBackground: Bool) {
        guard panel == nil else {
            panel?.present()
            return
        }
        build()
        if StartupPolicy.showsWindowAtStart(background: startsInBackground) {
            panel?.present()
        } else {
            presentIfNoTrayAppears()
        }
    }

    private func presentIfNoTrayAppears() {
        Task { [weak self] in
            try? await Task.sleep(for: StartupPolicy.trayWait)
            guard let self, StartupPolicy.showsWindowAfterWait(trayShown: self.tray?.isShown ?? false) else { return }
            self.panel?.present()
        }
    }

    private func build() {
        IconSearch.addFolder(folder.icons)
        let panel = PanelWindow(
            context: context,
            screens: screens,
            trayShown: { [weak self] in self?.tray?.isShown ?? false },
            quit: { [weak self] in self?.application.quit() })
        application.add(panel.window)
        self.panel = panel
        theme = ThemeApplier(context: context, window: panel.window)
        tray = TrayController(
            iconFolder: folder.trayIcons,
            open: { [weak self] in self?.panel?.toggle() },
            addSubscription: { [weak self] in self?.panel?.addSubscription() },
            quit: { [weak self] in self?.application.quit() })
    }
}
