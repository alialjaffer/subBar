import GtkKit
import SubbarCore
import SubbarState

@MainActor
func themeSwatchMenu(
    _ theme: Theme, model: ThemeModel, close: @escaping @MainActor () -> Void
) -> Box {
    func item(_ label: String, danger: Bool = false, _ action: @escaping @MainActor () -> Void) -> Button {
        Button(label) {
            close()
            action()
        }
        .css("popover-row", danger ? "critical-text" : "text-12")
        .accessibleLabel(label)
    }
    var items = [item("Save as File…") { ThemeFileActions.saveAsFile(theme, model: model) }]
    if theme.origin == .custom, let file = model.file(of: theme) {
        items.append(item("Show in File Manager") { ThemeFileActions.showInFileManager(file) })
        items.append(item("Remove theme", danger: true) { model.remove(theme) })
    }
    return Box(.vertical, spacing: 2, children: items).margin(6)
}
