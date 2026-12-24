import Foundation
import GtkKit
import SubbarCore

@MainActor
func editorSignInFields(model: EditorModel, provider: UsageProvider) -> Widget {
    switch provider.profile.signIns {
    case .one:
        return Box(.vertical)
    case .listed:
        return EditorSignInChoices(model: model, service: provider.profile.service)
    case .folders(let variable, let standard):
        let folder = Entry(
            placeholder: standard,
            get: { model.read { $0.signIn } },
            set: { text in model.edit { $0.signIn = text } }
        )
        .themedField()
        .tooltip("For a second account, enter the folder that you use as \(variable)")
        .accessibleLabel("Account folder")
        let missing = editorFieldNote("This folder does not exist.", critical: true)
        return Box(.vertical, spacing: 14, children: [
            stackedField("Account folder", folder),
            editorVisibility(missing) { model.read { $0.usageAccount?.signInFolderExists == false } },
        ])
    }
}
