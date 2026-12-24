import Foundation
import GtkKit
import SubbarLinuxStyle

@MainActor
func editorDetailsRow(model: EditorModel, bundledHelper: URL, submit: @escaping @MainActor () -> Void) -> Widget {
    let chevron = RotatedScaled(Icon(IconName.chevronDown.resourceName, pixelSize: 9))
    chevron.bind { [weak chevron] _ in
        chevron?.setTransform(angleDegrees: model.shape.showsDetails ? 180 : 0, scale: 1)
    }
    let more = Button(child: Box(.horizontal, spacing: 6, children: [
        Label("More details").css("text-12-medium"),
        chevron,
    ]).align(horizontal: .start, vertical: .center)) { model.toggleDetails() }
        .css("flat", "secondary")
        .accessibleLabel("More details")
    let details = Box(.vertical, spacing: 14, children: [
        editorCategoryRow(model: model),
        editorUsageChoices(model: model),
        editorUsageFields(model: model, bundledHelper: bundledHelper, submit: submit),
        editorLabelRow(model: model, submit: submit),
        editorIconSearchRow(model: model, submit: submit),
    ])
    return Box(.vertical, spacing: 14, children: [
        more.align(horizontal: .start),
        editorVisibility(details) { model.shape.showsDetails },
    ])
}
