import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
public final class EditorScreen: Box {
    private let model: EditorModel
    private let onChange: @MainActor (Bool) -> Void
    private let onSave: @MainActor (Subscription, String?) -> Void
    private let onDelete: @MainActor (Subscription.ID) -> Void
    private let onClose: @MainActor () -> Void
    private var reportedChange = false

    public init(
        subscription: Subscription?,
        day: CalendarDay,
        mainCurrency: String,
        context: AppContext,
        bundledHelper: URL,
        onChange: @escaping @MainActor (Bool) -> Void = { _ in },
        onSave: @escaping @MainActor (Subscription, String?) -> Void,
        onDelete: @escaping @MainActor (Subscription.ID) -> Void,
        onDetect: (@MainActor () -> Void)? = nil,
        onClose: @escaping @MainActor () -> Void
    ) {
        let model = EditorModel(subscription: subscription, day: day, mainCurrency: mainCurrency, context: context)
        self.model = model
        self.onChange = onChange
        self.onSave = onSave
        self.onDelete = onDelete
        self.onClose = onClose
        super.init(.vertical)
        append(Live { [weak self] () -> Widget in
            guard let self else { return Box(.vertical) }
            var trailing: [Widget] = []
            if let subscription {
                trailing.append(editorDeleteButton(model: self.model) { [weak self] in self?.deleteTapped(subscription.id) })
            }
            let back = iconButton(.chevronLeft, label: "Back") { [weak self] in self?.requestClose() }
            return headerBar(title: self.title(for: self.model.shape.kind), leading: [back], trailing: trailing)
        })
        append(ScrollArea(EditorForm(model: model, bundledHelper: bundledHelper, onDetect: onDetect) { [weak self] in self?.save() }).vexpand())
        append(Live { [weak self] () -> Widget in self?.discardPrompt() ?? Box(.vertical) })
        append(saveButton())
        onKey("s", modifiers: .control) { [weak self] in
            self?.save()
            return true
        }
        onKey("Escape") { [weak self] in
            self?.escape()
            return true
        }
        bind { [weak self] _ in self?.reportChange() }
        let icons = context.icons
        Task { await icons.loadPopular() }
    }

    private func title(for kind: SubscriptionDraft.Kind) -> String {
        switch (kind, model.isNew) {
        case (.subscription, true): "Add subscription"
        case (.subscription, false): "Edit subscription"
        case (.usage, true): "Add AI usage"
        case (.usage, false): "Edit AI usage"
        }
    }

    private func saveButton() -> Widget {
        let button = Button(model.isNew ? "Add to calendar" : "Save") { [weak self] in self?.save() }
            .buttonRole(.primary)
            .sizeRequest(height: 38)
            .hexpand()
        let model = model
        button.bind { [weak button] _ in
            guard let button else { return }
            let kind = model.read { $0.kind }
            let label = model.isNew ? (kind == .subscription ? "Add to calendar" : "Add AI usage") : "Save"
            _ = button.title(label).sensitive(model.read { $0.subscription != nil })
        }
        return Box(.vertical, children: [button]).margin(top: 14, leading: 22, bottom: 14, trailing: 22)
    }

    private func discardPrompt() -> Widget {
        guard model.shape.isConfirmingDiscard else { return Box(.vertical) }
        return editorDiscardPrompt(
            onKeep: { [weak self] in self?.keepEditing() },
            onDiscard: { [weak self] in self?.onClose() })
    }

    private func keepEditing() {
        model.update { $0.isConfirmingDiscard = false }
    }

    private func requestClose() {
        guard model.isChanged else {
            onClose()
            return
        }
        model.update { $0.isConfirmingDiscard = true }
    }

    private func escape() {
        if model.shape.isConfirmingDiscard {
            keepEditing()
        } else {
            requestClose()
        }
    }

    private func deleteTapped(_ id: Subscription.ID) {
        if model.shape.isConfirmingDelete {
            onDelete(id)
        } else {
            model.update { $0.isConfirmingDelete = true }
        }
    }

    private func save() {
        guard let subscription = model.draft.subscription else { return }
        onSave(subscription, model.draft.newAPIKey)
    }

    private func reportChange() {
        let changed = model.isChanged
        guard changed != reportedChange else { return }
        reportedChange = changed
        onChange(changed)
    }
}
