import GtkKit
import SubbarCore

@MainActor
func editorCycleRow(model: EditorModel) -> Widget {
    let choice = SegmentedChoice(
        options: BillingCycle.allCases.map { (value: $0, label: $0.label) },
        selection: model.draft.cycle
    ) { cycle in
        model.edit { $0.cycle = cycle }
    }
    choice.bind { [weak choice] _ in
        choice?.select(model.read { $0.cycle })
    }
    return stackedField("Billed", choice)
}
