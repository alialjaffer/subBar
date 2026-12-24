import GtkKit

@MainActor
public func activatableRow(_ row: Widget, label: String, action: @escaping @MainActor () -> Void) -> Widget {
    Button(child: row, onClick: action)
        .css("activatable-row")
        .accessibleLabel(label)
}
