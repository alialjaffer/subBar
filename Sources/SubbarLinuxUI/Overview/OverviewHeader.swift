import GtkKit
import SubbarLinuxStyle
import SubbarState

@MainActor
func overviewHeader(actions: OverviewActions) -> Widget {
    let model = actions.model
    let add = iconButton(.plus, label: "Add subscription") { actions.navigate(.adding(model.today)) }
    let themes = iconButton(.paintpalette, label: "Themes") { actions.toggleSide(.themes) }
    let statistics = iconButton(.chartBarXaxis, label: "Statistics") { actions.navigate(.statistics) }
    let all = iconButton(.listBullet, label: "All subscriptions") { actions.navigate(.all) }
    let settings = Live { [actions] in settingsButton(actions) }
    return headerBar(leading: [add, themes], trailing: [statistics, all, settings])
}

@MainActor
private func settingsButton(_ actions: OverviewActions) -> Widget {
    let isAvailable = actions.context.updates.isAvailable
    let label = isAvailable ? "Settings, update available" : "Settings"
    let button = iconButton(.gearshape, label: label) { actions.toggleSide(.settings) }
    guard isAvailable else { return button }
    let dot = Label("\u{25CF}").css("critical-text", "text-8").align(horizontal: .end, vertical: .start)
    return Overlay(child: button, overlays: [dot])
}
