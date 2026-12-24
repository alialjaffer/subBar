import GtkKit

@MainActor
func editorIconSearchRow(model: EditorModel, submit: @escaping @MainActor () -> Void) -> Widget {
    let search = Entry(placeholder: "Search the App Store")
        .themedField()
        .hexpand()
        .accessibleLabel("Icon search")
    search.onChange { model.changeIconQuery($0) }
    search.onSubmit { _ in submit() }
    let noIcon = editorVisibility(
        Button("No icon") { model.chooseListing(nil) }.buttonRole(.pill).accessibleLabel("No icon")
    ) { model.shape.appID != nil }
    let results = editorVisibility(
        editorAppStrip(model: model, source: { model.iconSearch.results }) { model.chooseListing($0) }
    ) { !model.iconQuery.isEmpty }
    let field = Box(.horizontal, spacing: 6, children: [search, noIcon])
    return stackedField("Icon from another app", Box(.vertical, spacing: 10, children: [field, results]))
}
