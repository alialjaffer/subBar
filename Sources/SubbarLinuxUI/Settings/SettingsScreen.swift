import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
import SubbarLinuxStyle
import SubbarState

@MainActor
public final class SettingsScreen: Box {
    public static let width = 212

    public init(
        context: AppContext,
        transfer: SubscriptionTransfer,
        version: String,
        defaults: UserDefaults = .standard,
        launchAtLogin: LaunchAtLogin = LaunchAtLogin(),
        onClose: @escaping @MainActor () -> Void,
        onQuit: @escaping @MainActor () -> Void
    ) {
        let state = SettingsState()
        state.launchesAtLogin = launchAtLogin.isEnabled
        let preferences = SettingsPreferences(defaults: defaults)
        let updates = context.updates

        let header = Box(.horizontal, spacing: 8, children: [
            Label("Settings").css("title-15").xalign(0).hexpand(),
            iconButton(.xmark, label: "Close settings", action: onClose),
        ])
        .margin(top: 14, leading: 14, bottom: 0, trailing: 14)

        state.firstWeekday = preferences.firstWeekday
        let week = SegmentedChoice(
            options: [7, 1, 2].map { (value: $0, label: WeekdayLabels.abbreviated($0)) },
            selection: state.firstWeekday
        ) { value in
            state.firstWeekday = value
            preferences.firstWeekday = value
        }
        week.bind { [weak week] _ in
            week?.select(state.firstWeekday)
        }

        let upcoming = SettingsSwitchRow(label: "Show upcoming", isOn: preferences.showsUpcoming) {
            preferences.showsUpcoming = $0
        }

        let themed = SettingsSwitchRow(
            label: "Subscription icons follow theme", isOn: preferences.iconsFollowTheme
        ) {
            preferences.iconsFollowTheme = $0
        }

        let login = SettingsSwitchRow(label: "Open at login", isOn: state.launchesAtLogin) { enabled in
            do {
                try launchAtLogin.set(enabled)
                state.loginError = nil
            } catch {
                state.loginError = error.localizedDescription
            }
            state.launchesAtLogin = launchAtLogin.isEnabled
        }
        login.bind { [weak login] _ in
            login?.isOn = state.launchesAtLogin
        }

        let loginError = Label("").css("text-11", "critical-text").wrap().xalign(0)
        loginError.bind { [weak loginError] _ in
            loginError?.setText(state.loginError ?? "")
            loginError?.visible(state.loginError != nil)
        }

        let export = Button("Export…") { Task { await transfer.exportFile() } }.buttonRole(.secondary)
        let importButton = Button("Import…") { Task { await transfer.importFile() } }.buttonRole(.secondary)
        let csv = stackedField("Subscriptions as CSV", Box(.horizontal, spacing: 8, children: [export, importButton]))

        let content = Box(.vertical, spacing: 18, children: [
            SettingsUpdateSection(updates: updates, version: version, showsWhenAvailable: true),
            stackedField("Main currency", CurrencyField(context: context, state: state)),
            stackedField("Week starts on", week),
            upcoming,
            login,
            loginError,
            themed,
            csv,
            SettingsUpdateSection(updates: updates, version: version, showsWhenAvailable: false),
        ])
        .margin(14)

        let quit = Button("Quit Subbar", onClick: onQuit)
            .buttonRole(.secondary)
            .align(horizontal: .center)
            .margin(14)

        super.init(.vertical, children: [header, ScrollArea(content).vexpand(), quit])
        css("side-panel").sizeRequest(width: Self.width)
    }
}
