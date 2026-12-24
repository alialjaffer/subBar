import GtkKit

@MainActor
func editorDeleteButton(model: EditorModel, action: @escaping @MainActor () -> Void) -> Button {
    let button = Button("Delete", onClick: action)
        .buttonRole(.danger)
        .sizeRequest(height: 28)
        .accessibleLabel("Delete subscription")
    button.bind { [weak button] _ in
        _ = button?.title(model.shape.isConfirmingDelete ? "Delete it" : "Delete")
    }
    return button
}
