import GtkKit
import SubbarCore
import SubbarState

@MainActor
public final class ThemeEditor: Box {
    public static let width = 248

    public init(model: ThemeModel) {
        let name = Entry(
            placeholder: "Theme name",
            get: { model.draft?.content.name ?? "" },
            set: { model.draft?.content.name = $0 }
        )
        .themedField(.large)
        .accessibleLabel("Theme name")
        let content = Box(.vertical, spacing: 20, children: [
            name,
            themeAppearanceSwitch(model),
            themeColorsSection(model),
            themeFontsSection(model),
            themeShapeSection(model),
            themeCalendarSection(model),
            themeLimitsSection(model),
            themeBackdropSection(model),
        ])
        .margin(14)
        let scroll = ScrollArea(content).vexpand()
        super.init(.vertical, children: [scroll, themeEditorFooter(model)])
        _ = css("side-panel")
            .sizeRequest(width: Self.width)
            .vexpand()
    }
}
