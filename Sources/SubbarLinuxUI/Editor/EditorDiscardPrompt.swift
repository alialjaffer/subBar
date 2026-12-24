import GtkKit

@MainActor
func editorDiscardPrompt(
    onKeep: @escaping @MainActor () -> Void,
    onDiscard: @escaping @MainActor () -> Void
) -> Widget {
    let keep = Button("Keep editing", onClick: onKeep).buttonRole(.pill)
    let discard = Button("Discard", onClick: onDiscard).buttonRole(.danger)
    return Box(.horizontal, spacing: 8, children: [
        Label("Discard changes?").css("text-11-5").xalign(0).hexpand(),
        keep,
        discard,
    ])
    .margin(top: 0, leading: 22, bottom: 8, trailing: 22)
}
