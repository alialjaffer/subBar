import CGtk
import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
func moveDialogSlot(actions: OverviewActions) -> Widget {
    Live { [actions] in moveDialog(actions) }
        .expand()
        .bind { [actions] widget in widget.visible(actions.model.pendingMove != nil) }
}

@MainActor
private func moveDialog(_ actions: OverviewActions) -> Widget {
    guard let pending = actions.model.pendingMove else { return Box() }
    let name = pending.subscription.name
    let move = Button("Move") { actions.confirmMove() }.buttonRole(.primary)
    _ = move.onAppear { [weak move] in _ = gtk_widget_grab_focus(move?.pointer) }
    let content = Box(.vertical, spacing: 12, children: [
        subscriptionIcon(pending.subscription, size: 48, context: actions.context),
        Label("Move \(name)?").css("title-15").align(horizontal: .center),
        Label("\(pending.from.longLabel) → \(pending.to.longLabel)").css("text-13-medium"),
        Label("This changes the billing date for all \(pending.subscription.cycle.rawValue) charges.")
            .css("text-11-5", "secondary").wrap().xalign(0.5),
        Box(.horizontal, spacing: 8, children: [
            Button("Cancel") { actions.cancelMove() }.buttonRole(.secondary),
            move,
        ]).align(horizontal: .center),
    ])
    .align(horizontal: .center)
    .margin(20)
    let card = Box(.vertical, children: [content]).css("card").sizeRequest(width: 290)
    let column = Box(.vertical, children: [Box(.vertical).vexpand(), card, Box(.vertical).vexpand()])
    let centered = Box(.horizontal, children: [Box(.vertical).hexpand(), column, Box(.vertical).hexpand()]).expand()
    let dim = Canvas { cr, width, height in
        cr.rectangle(x: 0, y: 0, width: width, height: height)
        cr.fill(color: RGBA(hex: 0x000000, alpha: 0.35))
    }
    .expand()
    .align(horizontal: .fill, vertical: .fill)
    .onClick { actions.cancelMove() }
    return Overlay(child: dim, overlays: [centered]).expand()
        .onKey("Escape") { actions.cancelMove(); return true }
        .onKey("Return") { actions.confirmMove(); return true }
}
