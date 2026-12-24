import GtkKit

@MainActor
func editorLabelRow(model: EditorModel, submit: @escaping @MainActor () -> Void) -> Widget {
    let badge = Entry(
        placeholder: "WRK",
        get: { model.read { $0.badge } },
        set: { text in model.edit { $0.badge = text } }
    )
    .themedField()
    .sizeRequest(width: 72)
    .accessibleLabel("Label on the icon")
    badge.onSubmit { _ in submit() }
    return stackedField("Label on the icon", Box(.horizontal, children: [badge]).align(horizontal: .start))
}
