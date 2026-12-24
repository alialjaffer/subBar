import GtkKit
import SubbarCore
import SubbarState

@MainActor
let themeFallbackColor = HexColor(hue: 0, saturation: 0, brightness: 0)

@MainActor
func draftColorRow(
    _ model: ThemeModel,
    label: String,
    read: @escaping @MainActor (ThemeColors) -> HexColor,
    write: @escaping @MainActor (inout ThemeColors, HexColor) -> Void
) -> ThemeColorRow {
    ThemeColorRow(
        label: label,
        read: { model.draft?[model.editedAppearance].map(read) ?? themeFallbackColor },
        border: { model.draft?[model.editedAppearance]?.border ?? themeFallbackColor },
        write: { color in
            let appearance = model.editedAppearance
            guard var colors = model.draft?[appearance] else { return }
            write(&colors, color)
            model.draft?[appearance] = colors
        },
        appearance: { model.editedAppearance }
    )
}
