import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
import SubbarLinuxUI
import SubbarState

let background = StartupPolicy.isBackground(CommandLine.arguments)
let folder = AppFolder.current
BundledFonts.register(folder: folder.fonts)
let application = Application(id: "com.subbar.app")
if application.isRunningElsewhere() {
    if !background {
        application.run()
    }
    exit(0)
}
let finder = AppFinder(catalog: AppStoreClient())
let version = BuildInfo(appFolder: folder.url).map { String($0.commit.prefix(7)) } ?? "dev"
let helper = folder.url.appending(path: "subbar-statusline")
let screens = Screens(
    overview: { route in
        OverviewScreen(
            context: route.context,
            model: route.overview,
            navigate: route.show,
            toggleSide: route.toggleSidePanel)
    },
    editor: { route, subscription, day in
        EditorScreen(
            subscription: subscription,
            day: day,
            mainCurrency: route.context.currency.main,
            context: route.context,
            bundledHelper: helper,
            onChange: route.setHasUnsavedSubscription,
            onSave: { saved, apiKey in
                route.context.store.save(saved, apiKey: apiKey, editedFrom: subscription)
                if saved.warnBelow != nil {
                    let alerts = route.context.alerts
                    Task { await alerts.requestPermission() }
                }
                route.setHasUnsavedSubscription(false)
                route.show(.overview)
            },
            onDelete: { id in
                route.context.store.delete(id)
                route.setHasUnsavedSubscription(false)
                route.show(.overview)
            },
            onDetect: { route.show(.detecting(day)) },
            onClose: {
                route.setHasUnsavedSubscription(false)
                route.show(.overview)
            })
    },
    detecting: { route, day in
        DetectedAccountsScreen(
            context: route.context, search: AccountSearch(secrets: KeyringStore()), bundledHelper: helper,
            today: route.today, onAdded: { route.show(.overview) }, onClose: { route.show(.adding(day)) })
    },
    all: { route in
        Live {
            guard let palette = route.context.palette else { return Box() }
            return AllSubscriptionsScreen(
                subscriptions: route.context.store.subscriptions,
                today: route.today,
                context: route.context,
                palette: palette,
                onEdit: { route.show(.editor($0)) },
                onAdd: { route.show(.adding(route.today)) },
                onClose: { route.show(.overview) })
        }
    },
    statistics: { route in
        Live {
            guard let palette = route.context.palette else { return Box() }
            return StatisticsScreen(
                subscriptions: route.context.store.subscriptions,
                today: route.today,
                context: route.context,
                palette: palette,
                onEdit: { route.show(.editor($0)) },
                onClose: { route.show(.overview) })
        }
    },
    settings: { route in
        SettingsScreen(
            context: route.context,
            transfer: SubscriptionTransfer(
                store: route.context.store,
                currency: route.context.currency,
                finder: finder),
            version: version,
            onClose: route.closeSidePanel,
            onQuit: route.quit)
    },
    themes: { route in
        ThemeSidebar(
            model: route.context.themes,
            prefersDark: { Styles.prefersDark },
            defaults: .standard,
            onClose: route.closeSidePanel)
    }
)
let shell = Shell(application: application, folder: folder, screens: screens)
application.onActivate { shell.activate(startsInBackground: background) }
exit(application.run())
