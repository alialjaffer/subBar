import GtkKit
import SubbarState

@MainActor
func themeEditorFooter(_ model: ThemeModel) -> Box {
    let cancel = Button("Cancel") { model.cancelEditing() }
        .buttonRole(.secondary)
        .hexpand()
        .accessibleLabel("Cancel editing")
    let save = Button("Save") { model.saveEditing() }
        .buttonRole(.primary)
        .hexpand()
        .accessibleLabel("Save theme")
    let content = Box(.vertical, spacing: 8, children: [
        themeErrorLabel(model),
        Box(.horizontal, spacing: 8, children: [cancel, save]),
    ])
    .margin(14)
    let divider = Box(.vertical).css("divider").sizeRequest(height: 1)
    return Box(.vertical, children: [divider, content])
}
