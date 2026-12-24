import GtkKit
import SubbarCore
import SubbarState

@MainActor
func themeAppearanceSwitch(_ model: ThemeModel) -> KeyedSection<Versions> {
    KeyedSection(key: { Versions(model) }) { versions in
        if versions.hasLight, versions.hasDark {
            let choice = SegmentedChoice(
                options: [(value: Theme.Appearance.light, label: "Light"), (value: .dark, label: "Dark")],
                selection: model.editedAppearance
            ) { appearance in
                model.editedAppearance = appearance
            }
            choice.bind { [weak choice] _ in choice?.select(model.editedAppearance) }
            return [choice]
        }
        let missing: Theme.Appearance = versions.hasLight ? .dark : .light
        let add = Button("Add a \(missing == .light ? "light" : "dark") version") {
            model.draft?.addVersion(missing)
            model.editedAppearance = missing
        }
        .buttonRole(.pill)
            .align(horizontal: .start)
        return [add]
    }
}
