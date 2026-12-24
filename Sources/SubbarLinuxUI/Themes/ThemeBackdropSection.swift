import GtkKit
import SubbarCore
import SubbarState

@MainActor
func themeBackdropSection(_ model: ThemeModel) -> Box {
    let failure = Label("").css("critical-text", "text-11").wrap().xalign(0).visible(false)
    let report: @MainActor (String) -> Void = { [weak failure] message in
        failure?.setText(message)
        failure?.visible(true)
    }
    let chips = FlowBox(
        children: ThemeStyle.Backdrop.allCases.map { backdropChip($0, model: model, report: report) },
        maxChildrenPerLine: 0, homogeneous: false, rowSpacing: 6, columnSpacing: 6)
    let details = KeyedSection(key: { model.draft?.content.style.backdrop }) { backdrop in
        backdropDetails(backdrop, model: model, report: report)
    }
    return Box(.vertical, spacing: 10, children: [themeSectionTitle("Background"), chips, details, failure])
}

@MainActor
private func backdropChip(
    _ backdrop: ThemeStyle.Backdrop, model: ThemeModel, report: @escaping @MainActor (String) -> Void
) -> Button {
    let chip = Button(child: Label(backdropLabel(backdrop)).css("text-11-5-medium")) {
        model.draft?.content.style.backdrop = backdrop
        guard backdrop == .picture, model.draft?.content.picture == nil else { return }
        ThemeFileActions.choosePicture(model: model, onFailure: report)
    }
    .css("chip")
    .accessibleLabel(backdropLabel(backdrop))
    chip.bind { [weak chip] _ in
        chip?.cssClass("selected", enabled: model.draft?.content.style.backdrop == backdrop)
    }
    return chip
}

@MainActor
private func backdropDetails(
    _ backdrop: ThemeStyle.Backdrop?, model: ThemeModel, report: @escaping @MainActor (String) -> Void
) -> [Widget] {
    switch backdrop {
    case .gradient?, .wash?:
        return (0..<4).map { index in
            draftColorRow(
                model, label: "Color \(index + 1)",
                read: { $0.washes?[index] ?? themeFallbackColor },
                write: { $0.washes?[index] = $1 })
        }
    case .picture?:
        let choose = Button("Choose picture…") {
            ThemeFileActions.choosePicture(model: model, onFailure: report)
        }
        .buttonRole(.pill)
            .align(horizontal: .start)
        return [
            choose,
            themeSliderRow(
                "Fade", range: ThemeStyle.pictureFadeRange, step: 0.01,
                read: { model.draft?.content.style.pictureFade ?? 0.65 },
                write: { model.draft?.content.style.pictureFade = $0 }),
        ]
    case .none?, nil:
        return []
    }
}

private func backdropLabel(_ backdrop: ThemeStyle.Backdrop) -> String {
    switch backdrop {
    case .none: "Plain"
    case .gradient: "Gradient"
    case .wash: "Soft washes"
    case .picture: "Picture"
    }
}
