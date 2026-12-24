import Foundation
import GtkKit
import SubbarCore

@MainActor
func editorUsageFields(model: EditorModel, bundledHelper: URL, submit: @escaping @MainActor () -> Void) -> Widget {
    Live { () -> Widget in
        guard let provider = model.shape.usage else { return Box(.vertical) }
        let parts = editorUsageParts(model: model, provider: provider, bundledHelper: bundledHelper, submit: submit)
        return Box(.vertical, spacing: 14, children: parts)
    }
}

@MainActor
private func editorUsageParts(
    model: EditorModel, provider: UsageProvider, bundledHelper: URL, submit: @escaping @MainActor () -> Void
) -> [Widget] {
    let profile = provider.profile
    switch profile.access {
    case .apiKey:
        let isNew = provider != model.savedProvider
        let key = SecureEntry(
            placeholder: isNew ? "Paste your key" : "Saved. Paste to replace.",
            get: { "" },
            set: { text in model.edit { $0.apiKey = text } }
        )
        .css("field")
        .accessibleLabel("API key")
        key.onSubmit { _ in submit() }
        var parts: [Widget] = [stackedField("API key", key)]
        if let note = profile.note { parts.append(editorFieldNote(note)) }
        return parts
    case .tool(let name):
        var parts = [editorLocationField(model: model, label: "\(name) location", provider: provider, submit: submit)]
        let dependent = Box(.vertical, spacing: 14, children: [
            profile.note.map { editorFieldNote($0) } ?? Box(.vertical),
            editorSignInFields(model: model, provider: provider),
        ])
        parts.append(editorVisibility(dependent) { model.read { $0.usageAccount?.locationExists ?? true } })
        return parts
    case .folder:
        let location = editorLocationField(model: model, label: "Tool folder", provider: provider, submit: submit)
        let claude = editorClaudeRow(model: model, bundledHelper: bundledHelper)
        return [location, editorVisibility(claude) { model.read { $0.usageAccount?.locationExists ?? true } }]
    }
}

@MainActor
private func editorLocationField(
    model: EditorModel, label: String, provider: UsageProvider, submit: @escaping @MainActor () -> Void
) -> Widget {
    let standard = UsageAccount(provider: provider, subscriptionID: UUID()).defaultLocation ?? ""
    let location = Entry(
        placeholder: standard,
        get: { model.read { $0.toolLocation } },
        set: { text in model.edit { $0.toolLocation = text } }
    )
    .themedField()
    .tooltip("Leave empty to use \(standard)")
    .accessibleLabel(label)
    location.onSubmit { _ in submit() }
    let missing = editorFieldNote(
        "\(provider.profile.service) was not found at this location.", critical: true)
    return Box(.vertical, spacing: 14, children: [
        stackedField(label, location),
        editorVisibility(missing) { model.read { $0.usageAccount?.locationExists == false } },
    ])
}
