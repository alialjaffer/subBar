import CGtk
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
final class SwatchMenuHandle {
    var popover: Popover?
}

@MainActor
func themeSwatch(_ theme: Theme, model: ThemeModel, appearance: Theme.Appearance) -> Button {
    let palette = LinuxPalette(theme: theme, appearance: appearance)
    let previewBox = Box(.vertical, children: [themePreviewCanvas(palette)]).css("theme-preview")
    let name = Label(theme.name).css("text-11").ellipsize(.end).xalign(0).hexpand()
    let content = Box(.vertical, spacing: 5, children: [previewBox, name])
    let menu = SwatchMenuHandle()
    let button = Button(child: content) { model.select(theme) }
        .css("theme-swatch")
        .accessibleLabel(theme.name)
    button.onHover { isInside in model.hoverChanged(over: theme, isInside: isInside) }
    button.onRightClick { [weak button] in showMenu(menu, theme, model, button) }
    button.onKey("F10", modifiers: .shift) { [weak button] in
        showMenu(menu, theme, model, button)
        return true
    }
    button.bind { [weak previewBox, weak name] widget in
        let isSelected = model.selected?.id == theme.id
        widget.cssClass("selected", enabled: isSelected)
        previewBox?.cssClass("selected", enabled: isSelected)
        name?.cssClass("text-11-semibold", enabled: isSelected).cssClass("text-11", enabled: !isSelected)
    }
    return button
}

@MainActor
private func showMenu(_ handle: SwatchMenuHandle, _ theme: Theme, _ model: ThemeModel, _ anchor: Button?) {
    guard let anchor else { return }
    if handle.popover == nil {
        let popover = Popover(content: themeSwatchMenu(theme, model: model) { [weak handle] in
            handle?.popover?.hide()
        })
        handle.popover = popover
        gtk_widget_set_parent(popover.pointer, anchor.pointer)
    }
    handle.popover?.show()
}
