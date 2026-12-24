import GtkKit
import SubbarCore
import SubbarState

@MainActor
func editorKindRow(model: EditorModel) -> Widget {
    let choice = SegmentedChoice(
        options: [(value: SubscriptionDraft.Kind.subscription, label: "Subscription"), (.usage, "AI usage")],
        selection: model.read { $0.kind }
    ) { kind in
        model.chooseKind(kind)
    }
    choice.bind { [weak choice] _ in
        choice?.select(model.read { $0.kind })
    }
    return choice
}

@MainActor
func editorUsageHint(model: EditorModel) -> Widget {
    Live { () -> Widget in
        guard model.shape.kind == .subscription, let provider = model.shape.suggestedUsage else {
            return Box(.vertical)
        }
        return Button("Show \(provider.profile.planName) limits too") {
            model.chooseKind(.usage)
        }
        .buttonRole(.pill)
        .align(horizontal: .start)
    }
}

@MainActor
func editorCategoryRow(model: EditorModel) -> Widget {
    Live { () -> Widget in
        let selected = model.shape.category
        let chips = SubscriptionCategory.allCases.map { category in
            editorChip(category.label, isSelected: selected == category) { model.chooseCategory(category) }
        }
        return stackedField("Category", editorChipFlow(chips))
    }
}

@MainActor
func editorUsageChoices(model: EditorModel) -> Widget {
    Live { () -> Widget in
        let selected = model.shape.usage
        let chips = UsageProvider.allCases.map { provider in
            editorChip(provider.profile.label, isSelected: selected == provider) { model.chooseUsage(provider) }
        }
        return stackedField("Service", editorChipFlow(chips))
    }
}
