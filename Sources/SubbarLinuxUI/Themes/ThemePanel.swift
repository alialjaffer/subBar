import GtkKit

@MainActor
public func themePanel(context: AppContext, onClose: @escaping @MainActor () -> Void) -> Widget {
    guard context.themes.draft == nil else { return ThemeEditor(model: context.themes) }
    return ThemeSidebar(
        model: context.themes, prefersDark: { Styles.prefersDark }, preferences: context.preferences,
        onClose: onClose)
}
