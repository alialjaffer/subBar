import GtkKit
import SubbarCore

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
        var chips = [editorChip("None", isSelected: selected == nil) { model.chooseUsage(nil) }]
        chips += UsageProvider.allCases.map { provider in
            editorChip(provider.profile.label, isSelected: selected == provider) { model.chooseUsage(provider) }
        }
        return stackedField("AI limits", editorChipFlow(chips))
    }
}
