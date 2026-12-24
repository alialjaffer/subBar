import GtkKit
import SubbarCore

@MainActor
final class EditorSignInChoices: Box {
    private let model: EditorModel
    private let service: String
    private var signIns: [SignIn] = []
    private var loadedLocation: String?
    private var hasLoaded = false
    private var renderedKey: String?
    private var loading: Task<Void, Never>?

    init(model: EditorModel, service: String) {
        self.model = model
        self.service = service
        super.init(.vertical, spacing: 14)
        bind { [weak self] _ in self?.refresh() }
    }

    private func refresh() {
        let location = model.read { $0.toolLocation }
        if !hasLoaded || location != loadedLocation {
            hasLoaded = true
            loadedLocation = location
            load()
        }
        let current = model.read { $0.signIn }
        let key = "\(current)|\(signIns.map(\.id).joined(separator: ","))"
        guard key != renderedKey else { return }
        renderedKey = key
        render(current: current)
    }

    private func load() {
        loading?.cancel()
        let account = model.read { $0.usageAccount }
        loading = Task { [weak self] in
            let found = try? await account?.signIns()
            guard !Task.isCancelled, let self else { return }
            self.signIns = found ?? []
            self.renderedKey = nil
            self.refresh()
        }
    }

    private func render(current: String) {
        removeAll()
        guard signIns.count > 1 || !current.isEmpty else { return }
        var chips = [editorChip("Active account", isSelected: current.isEmpty) { [model] in
            model.edit { $0.signIn = "" }
        }]
        chips += signIns.map { item in
            editorChip(item.label, isSelected: current == item.id) { [model] in
                model.edit { $0.signIn = item.id }
            }
        }
        append(stackedField("Account", editorChipFlow(chips)))
        if !current.isEmpty, !signIns.contains(where: { $0.id == current }) {
            append(editorFieldNote("This account is no longer in \(service). Choose another one.", critical: true))
        }
    }
}
