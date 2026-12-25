import GtkKit
import SubbarState

@MainActor
func updateBody(_ updates: UpdateModel) -> Widget {
    var children: [Widget] = []
    if updates.isAvailable, updates.activity != .installing {
        children.append(updateNews(version: updates.version, changes: updates.changes))
    }
    if let message = updates.message {
        children.append(PassingMessage(text: message) { updates.dismissMessage() })
    }
    if let action = updateAction(updates) {
        children.append(action)
    }
    return Box(.vertical, spacing: 10, children: children)
}

@MainActor
private func updateAction(_ updates: UpdateModel) -> Widget? {
    if updates.activity == .installing {
        return Box(.horizontal, spacing: 8, children: [
            Spinner().spinning(),
            Label("Building the update. subBar restarts when it is ready.")
                .css("text-11", "secondary").wrap().xalign(0).hexpand(),
        ])
    }
    if updates.isAvailable {
        return Button("Update and restart") { Task { await updates.install() } }
            .buttonRole(.primary)
            .sensitive(updates.activity == .none)
            .hexpand()
    }
    if updates.canUpdate {
        return Button(updates.activity == .checking ? "Checking…" : "Check for updates") {
            Task { await updates.check() }
        }
        .buttonRole(.pill)
        .sensitive(updates.activity != .checking)
    }
    return nil
}
