import GtkKit
import SubbarCore
import SubbarState

@MainActor
func updateFooter(_ updates: UpdateModel, version: String) -> Widget {
    let button = Live { updateButton(updates) }.sizeRequest(height: 32).vexpand(false)
    let caption = Live { updateCaption(updates, version: version) }.sizeRequest(height: 16)
    let changelog = linkButton("Changelog") { LinkOpener.open(Changelog.page) }
        .align(horizontal: .center)
    return Box(.vertical, spacing: 6, children: [button, caption, changelog])
        .margin(top: 10, leading: 14, bottom: 0, trailing: 14)
}

@MainActor
private func updateButton(_ updates: UpdateModel) -> Widget {
    guard let control = updates.control else { return Box() }
    let label = Label(control.title)
    let content: Widget = control == .installing
        ? Box(.horizontal, spacing: 8, children: [Spinner().spinning(), label]).align(horizontal: .center)
        : label
    let isOffer = if case .install = control { true } else { false }
    return Button(child: content) { Task { await updates.perform(control) } }
        .buttonRole(isOffer ? .primary : .secondary)
        .accessibleLabel(control.title)
        .cssClass("busy", !control.isEnabled)
        .sensitive(control.isEnabled)
        .expand()
}

@MainActor
private func updateCaption(_ updates: UpdateModel, version: String) -> Widget {
    switch updates.caption {
    case .version:
        var parts: [Widget] = [Label("Version \(version)").css("text-11", "secondary")]
        if updates.offersNews { parts.append(linkButton("What's new") { updates.toggleNews() }) }
        return Box(.horizontal, spacing: 8, children: parts).align(horizontal: .center)
    case .current:
        return PassingMessage(text: "You have the latest version.") { updates.forgetConfirmation() }
    case .restarting:
        return Label("subBar restarts when it is ready.").css("text-11", "secondary").xalign(0.5)
    }
}

@MainActor
private func linkButton(_ text: String, action: @escaping @MainActor () -> Void) -> Button {
    Button(child: Label(text).css("text-11", "secondary", "link"), onClick: action)
        .css("button-plain")
        .accessibleLabel(text)
}
