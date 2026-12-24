import Foundation
import GtkKit
import SubbarCore
import SubbarState

@MainActor
public final class ThemeSidebar: Box {
    public static let width = 156

    public init(
        model: ThemeModel,
        prefersDark: @escaping @MainActor () -> Bool,
        defaults: UserDefaults,
        onClose: @escaping @MainActor () -> Void
    ) {
        let header = Box(.horizontal, spacing: 0, children: [
            Label("Themes").css("title-15").xalign(0).hexpand(),
            iconButton(.xmark, label: "Close themes", action: onClose),
        ])
        let list = ScrollArea(themeList(model: model, prefersDark: prefersDark)).vexpand()
        let icons = ToggleRow(
            label: "Subscription icons follow theme",
            isOn: defaults.bool(forKey: PreferenceKey.iconsFollowTheme)
        ) { isOn in
            defaults.set(isOn, forKey: PreferenceKey.iconsFollowTheme)
        }
        let customize = Button("Customize") {
            guard let theme = model.selected else { return }
            model.startEditing(theme, in: prefersDark() ? .dark : .light)
        }
        .buttonRole(.primary)
        .accessibleLabel("Customize theme")
        let add = Button("Add…") { ThemeFileActions.addThemes(model: model) }
            .buttonRole(.pill)
            .hexpand()
            .tooltip("Add a theme file")
            .accessibleLabel("Add a theme file")
        let share = Button("Share…") {
            guard let theme = model.selected else { return }
            ThemeFileActions.saveAsFile(theme, model: model)
        }
        .buttonRole(.pill)
        .hexpand()
        .tooltip("Send this theme to somebody, or save it as a file")
        .accessibleLabel("Share theme")
        let content = Box(.vertical, spacing: 10, children: [
            header,
            list,
            themeErrorLabel(model),
            icons,
            customize,
            Box(.horizontal, spacing: 6, children: [add, share]),
        ])
        .margin(14)
        .vexpand()
        super.init(.vertical, children: [content])
        _ = css("side-panel")
            .sizeRequest(width: Self.width)
            .vexpand()
            .fileDropTarget { urls in
                importDroppedThemes(urls, model: model)
            }
            .onDisappear { model.endPreview() }
    }
}

@MainActor
func importDroppedThemes(_ urls: [URL], model: ThemeModel) {
    urls.forEach { model.add(from: $0) }
}
