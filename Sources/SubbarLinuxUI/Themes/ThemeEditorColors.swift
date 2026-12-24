import GtkKit
import SubbarCore
import SubbarState

@MainActor
func themeColorsSection(_ model: ThemeModel) -> Box {
    var children: [Widget] = [themeSectionTitle("Colors")]
    for role in ThemeColorRole.allCases {
        children.append(draftColorRow(
            model, label: role.label,
            read: { role.read($0) },
            write: { role.write($1, &$0) }))
    }
    let rings = draftColorRow(
        model, label: "Rings",
        read: { $0.rings ?? $0.text },
        write: { $0.rings = $1 })
    rings.bind { [weak rings, weak model] _ in
        guard let model else { return }
        let style = model.draft?.content.style
        rings?.visible(style?.calendar == .notebook && style?.rings != ThemeStyle.Rings.none)
    }
    children.append(rings)
    children.append(themeReadabilityLabel(model))
    return Box(.vertical, spacing: 10, children: children)
}

@MainActor
private func themeReadabilityLabel(_ model: ThemeModel) -> Label {
    let label = Label("").css("critical-text", "text-11").wrap().xalign(0)
    label.bind { [weak label, weak model] _ in
        let problems = model?.draft?[model?.editedAppearance ?? .light]?.readabilityProblems ?? []
        label?.setText("Hard to read: " + problems.joined(separator: ", ").lowercased() + ".")
        label?.visible(!problems.isEmpty)
    }
    return label
}
