import GtkKit
import SubbarCore
import SubbarState

@MainActor
func themeFontsSection(_ model: ThemeModel) -> Box {
    Box(.vertical, spacing: 10, children: [
        themeSectionTitle("Fonts"),
        ThemeFontRow(
            title: "Titles",
            read: { model.draft?.content.style.fonts.titles ?? ThemeStyle.Fonts.system },
            write: { model.draft?.content.style.fonts.titles = $0 }),
        ThemeFontRow(
            title: "Text",
            read: { model.draft?.content.style.fonts.text ?? ThemeStyle.Fonts.system },
            write: { model.draft?.content.style.fonts.text = $0 }),
        ThemeFontRow(
            title: "Numbers",
            read: { model.draft?.content.style.fonts.numbers ?? ThemeStyle.Fonts.system },
            write: { model.draft?.content.style.fonts.numbers = $0 }),
        themeSliderRow(
            "Text size", range: ThemeStyle.textScaleRange, step: 0.01,
            read: { model.draft?.content.style.textScale ?? 1 },
            write: { model.draft?.content.style.textScale = $0 }),
    ])
}

@MainActor
func themeShapeSection(_ model: ThemeModel) -> Box {
    Box(.vertical, spacing: 10, children: [
        themeSectionTitle("Shape"),
        themeSliderRow(
            "Roundness", range: ThemeStyle.radiusRange, step: 1,
            read: { model.draft?.content.style.radius ?? 18 },
            write: { model.draft?.content.style.radius = $0 }),
        themeSliderRow(
            "Icon roundness", range: ThemeStyle.iconRoundnessRange, step: 0.01,
            read: { model.draft?.content.style.iconRoundness ?? 0.23 },
            write: { model.draft?.content.style.iconRoundness = $0 }),
        themeSliderRow(
            "Icon tilt", range: ThemeStyle.iconTiltRange, step: 0.5,
            read: { model.draft?.content.style.iconTilt ?? 6 },
            write: { model.draft?.content.style.iconTilt = $0 }),
        themeChoiceRow(
            "Buttons", options: [(ThemeStyle.Buttons.rounded, "Rounded"), (.pill, "Pill")],
            read: { model.draft?.content.style.buttons ?? .rounded },
            write: { model.draft?.content.style.buttons = $0 }),
    ])
}

@MainActor
func themeCalendarSection(_ model: ThemeModel) -> Box {
    let rings = themeChoiceRow(
        "Rings", options: [(ThemeStyle.Rings.metal, "Wire"), (.none, "None")],
        read: { model.draft?.content.style.rings ?? .metal },
        write: { model.draft?.content.style.rings = $0 })
    rings.bind { [weak rings, weak model] _ in
        rings?.visible(model?.draft?.content.style.calendar == .notebook)
    }
    return Box(.vertical, spacing: 10, children: [
        themeSectionTitle("Calendar"),
        themeChoiceRow(
            "Page",
            options: [(ThemeStyle.Calendar.notebook, "Notebook"), (.panel, "Flat"), (.strip, "Minimal")],
            read: { model.draft?.content.style.calendar ?? .notebook },
            write: { model.draft?.content.style.calendar = $0 }),
        rings,
    ])
}

@MainActor
func themeLimitsSection(_ model: ThemeModel) -> Box {
    Box(.vertical, spacing: 10, children: [
        themeSectionTitle("AI limits"),
        themeChoiceRow(
            "Layout",
            options: [(ThemeStyle.Limits.strip, "Minimal"), (.list, "List")],
            read: { model.draft?.content.style.limits ?? .strip },
            write: { model.draft?.content.style.limits = $0 }),
    ])
}
