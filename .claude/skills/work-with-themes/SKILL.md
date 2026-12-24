---
name: work-with-themes
description: Create, edit, review, or debug Subbar themes, which are JSON files of hex colors, and add new color roles to the theme format. Use when asked for a new theme, a palette change, a stock theme, dark or light variants, or when a theme file fails to load.
---

# Work with themes

A theme is a JSON file with a `name` and a `light` section, a `dark` section, or both. If one section is missing, Subbar uses the other one and keeps its own window in that appearance.

- Stock themes are in `Resources/Themes`. The file name is the theme ID, so do not rename a shipped file.
- Added themes are in `~/Library/Application Support/Subbar/Themes`.
- `ThemeColors` in `Sources/SubbarCore/Theme/Theme.swift` defines the roles. Every role in the table is required, and every value is `#RRGGBB`.

| Role | Used for |
| --- | --- |
| `background` | The panel |
| `card`, `cardEdge` | The calendar page, and the pages behind it |
| `border` | Outlines, dividers, and the day under a dragged charge |
| `control` | Pill buttons, hovered rows, and the empty part of a meter |
| `badge` | The day number on an icon |
| `text`, `secondaryText`, `mutedText` | Main text, supporting text, and weekday names |
| `accent`, `accentText` | The main button, today, labels, and the text on them |
| `good`, `warning`, `critical` | Meters above 30%, from 30% to 11%, and at 10% or less |

Three more roles are optional. `highlight` and `highlightText` color the selected option, switches, and icon labels. Without them, `accent` does that work. `washes` is a list of up to four pigments for the painted backdrop.

The optional `style` section changes shapes. Leave out a key to get the first value.

| Key | Values |
| --- | --- |
| `corners` | `round`, `square` |
| `typeface` | `system`, `serif` for Fraunces titles, Karla text, and Spline Sans Mono figures |
| `calendar` | `notebook` with rings and stacked pages, `panel` for a flat card |
| `backdrop` | `none`, `paint` for brush strokes and paper grain. A dab of `highlight` crosses the sky as the month passes. |

The Subbar theme follows the Plein Air system: cream paper and never white, violet ink and never black, violet shadows, and pastel pigments that carry meaning. Keep to that when you change it.

If people turn on **Subscription icons follow theme**, `IconTint` redraws each app icon from `control` to `accent`. Those two roles need clear contrast.

## Create a theme

1. Copy `Resources/Themes/subbar.json`.
2. If the theme follows a published palette, take the hex codes from its official repository and check its license. Do not write them from memory.
3. Assign the roles. `card` must stand out from `background`, or `border` must show its edge. `control` must be visible on `background`.
4. To ship it, save it in `Resources/Themes`, add its name and source to `README.md`, and run `make test`. The `stockThemesAreReadable` test checks contrast and names each pair that fails. Change the color, not the limit.
5. To try it, click the palette at the top of the panel, click **Add theme…**, and choose the file. Look at the calendar, the editor, and the settings in both appearances.

## Add a color role

Only add a role if no existing role fits, because it breaks every theme that people have made.

1. Add the role to `ThemeColors` as an optional value, and give `Palette` a fallback from an existing role.
2. Map it in `Sources/SubbarUI/Style/Palette.swift`, in both initializers.
3. Add it to every stock theme and to the table above.

## Use colors in views

- Read colors from `@Environment(\.palette)`. Do not use `Color.primary`, `.secondary`, `.red`, or a hex value in a view, because they ignore the theme.
- `ThemedSurface` sets the palette once, on `PanelView`.
- Menus, text fields, and date fields are system controls. They follow light or dark mode, not the theme.
