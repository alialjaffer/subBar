import Foundation
import GtkKit

@MainActor
final class EditorForm: Box {
    init(model: EditorModel, bundledHelper: URL, onDetect: (@MainActor () -> Void)?, submit: @escaping @MainActor () -> Void) {
        super.init(.vertical, spacing: 16)
        margin(top: 18, leading: 0, bottom: 14, trailing: 0)
        append(editorInset(editorKindRow(model: model)))
        if model.isNew, let onDetect {
            let detect = Button("Detect AI tools", onClick: onDetect).buttonRole(.secondary).sizeRequest(height: 34)
            append(editorVisibility(editorInset(detect)) { model.shape.kind == .usage })
        }
        append(editorVisibility(editorInset(editorUsageChoices(model: model))) { model.shape.kind == .usage })
        append(editorVisibility(editorInset(editorNameRow(model: model, submit: submit))) {
            model.shape.kind == .subscription || model.shape.usage != nil
        })
        append(editorVisibility(editorInset(editorUsageHint(model: model))) {
            model.shape.kind == .subscription && model.shape.suggestedUsage != nil
        })
        append(editorVisibility(editorAppStrip(model: model, source: { model.suggestions }) { model.pick($0) }) {
            model.shape.kind == .subscription
        })
        append(editorVisibility(editorInset(editorUsageFields(model: model, bundledHelper: bundledHelper, submit: submit))) {
            model.shape.kind == .usage && model.shape.usage != nil
        })
        let hasPlan = { model.shape.kind == .subscription || model.shape.usage != nil }
        let showsCharges = { model.shape.kind == .subscription || model.shape.hasCharges }
        append(editorVisibility(editorInset(editorPriceRow(model: model, submit: submit))) { hasPlan() && showsCharges() })
        append(editorVisibility(editorInset(editorCycleRow(model: model))) { hasPlan() && showsCharges() })
        append(editorVisibility(editorInset(editorDateRow(model: model))) { hasPlan() && showsCharges() })
        append(editorVisibility(editorInset(editorDetailsRow(model: model, submit: submit))) { hasPlan() })
    }
}

@MainActor
func editorInset(_ child: Widget) -> Widget {
    child.margin(top: 0, leading: 22, bottom: 0, trailing: 22)
}
