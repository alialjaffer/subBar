import GtkKit

@MainActor
func editorNameRow(model: EditorModel, submit: @escaping @MainActor () -> Void) -> Widget {
    let name = Entry(
        placeholder: "Netflix, Spotify, your gym…",
        get: { model.read { $0.name } },
        set: { model.changeName($0) }
    )
    .themedField()
    .sizeRequest(height: 34)
    .accessibleLabel("Name")
    name.onSubmit { _ in submit() }
    name.onAppear { [weak name] in
        if model.isNew { name?.focus() }
    }
    let field = stackedField("Name", name).hexpand()
    return Box(.horizontal, spacing: 20, children: [editorPreviewIcon(model: model), field]).align(vertical: .center)
}
