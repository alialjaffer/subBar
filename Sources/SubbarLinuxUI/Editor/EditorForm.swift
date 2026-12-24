import Foundation
import GtkKit

@MainActor
final class EditorForm: Box {
    init(model: EditorModel, bundledHelper: URL, submit: @escaping @MainActor () -> Void) {
        super.init(.vertical, spacing: 16)
        margin(top: 18, leading: 0, bottom: 14, trailing: 0)
        append(editorInset(editorNameRow(model: model, submit: submit)))
        append(editorAppStrip(model: model, source: { model.suggestions }) { model.pick($0) })
        append(editorInset(editorPriceRow(model: model, submit: submit)))
        append(editorInset(editorCycleRow(model: model)))
        append(editorInset(editorDateRow(model: model)))
        append(editorInset(editorDetailsRow(model: model, bundledHelper: bundledHelper, submit: submit)))
    }
}

@MainActor
func editorInset(_ child: Widget) -> Widget {
    child.margin(top: 0, leading: 22, bottom: 0, trailing: 22)
}
