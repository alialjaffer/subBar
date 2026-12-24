import GtkKit
import SubbarLinuxStyle
import SubbarState

@MainActor
func themeList(model: ThemeModel, prefersDark: @escaping @MainActor () -> Bool) -> Widget {
    Live {
        let appearance = ThemeAppearance.resolve(forced: nil, prefersDark: prefersDark())
        let swatches = model.themes.map { themeSwatch($0, model: model, appearance: appearance) }
        return Box(.vertical, spacing: 2, children: swatches)
    }
}
