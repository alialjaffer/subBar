import GtkKit

@MainActor
public final class PassingMessage: Box {
    private static let timeAway = Duration.seconds(3)

    private let onDismiss: @MainActor () -> Void
    private var dismissal: Task<Void, Never>?

    public init(text: String, onDismiss: @escaping @MainActor () -> Void) {
        self.onDismiss = onDismiss
        super.init(.vertical, children: [Label(text).css("text-11", "secondary").wrap().xalign(0.5)])
        accessibleLabel(text)
        onClick { [weak self] in self?.onDismiss() }
        onHover { [weak self] isInside in self?.hoverChanged(isInside) }
        schedule()
    }

    private func hoverChanged(_ isInside: Bool) {
        if isInside {
            dismissal?.cancel()
        } else {
            schedule()
        }
    }

    private func schedule() {
        dismissal?.cancel()
        dismissal = Task { [weak self] in
            try? await Task.sleep(for: Self.timeAway)
            guard !Task.isCancelled, let self else { return }
            self.onDismiss()
        }
    }
}
