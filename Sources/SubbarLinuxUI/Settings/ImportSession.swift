import GtkKit
import SubbarCore

@MainActor private var importSessions: [ObjectIdentifier: ImportSession] = [:]

@MainActor
final class ImportSession {
    private let title: String
    private let detail: String
    private let rows: [(id: Subscription.ID, text: String)]
    private let onFinish: @MainActor (Set<Subscription.ID>?) -> Void
    private var toggles: [(id: Subscription.ID, toggle: Toggle)] = []
    private var window: Window?
    private var isFinished = false

    init(
        title: String,
        detail: String,
        rows: [(id: Subscription.ID, text: String)],
        onFinish: @escaping @MainActor (Set<Subscription.ID>?) -> Void
    ) {
        self.title = title
        self.detail = detail
        self.rows = rows
        self.onFinish = onFinish
    }

    func start() {
        importSessions[ObjectIdentifier(self)] = self
        let window = Window(title: title)
            .resizable(false)
            .content(content())
            .onEscape { [weak self] in
                self?.finish(nil)
                return true
            }
            .onVisibility { [weak self] visible in
                if !visible { self?.finish(nil) }
            }
        self.window = window
        window.present()
    }

    private func content() -> Widget {
        var children: [Widget] = [
            Label(title).css("text-13-bold").xalign(0).wrap(),
            Label(detail).css("text-12-5", "secondary").xalign(0).wrap(),
        ]
        for row in rows {
            let toggle = Toggle(isOn: false).css("switch").accessibleLabel(row.text)
            toggles.append((id: row.id, toggle: toggle))
            children.append(Box(.horizontal, spacing: 8, children: [
                Label(row.text).css("text-12-5").xalign(0).wrap().hexpand(),
                toggle,
            ]))
        }
        let buttons = Box(.horizontal, spacing: 8, children: [
            Button("Cancel") { [weak self] in self?.finish(nil) }.buttonRole(.secondary),
            Button("Import") { [weak self] in self?.finish(self?.chosenIDs) }.buttonRole(.primary),
        ])
        .align(horizontal: .end)
        children.append(buttons)
        return Box(.vertical, spacing: 12, children: children).margin(16)
    }

    private var chosenIDs: Set<Subscription.ID> {
        Set(toggles.filter { $0.toggle.isOn }.map(\.id))
    }

    private func finish(_ chosen: Set<Subscription.ID>?) {
        guard !isFinished else { return }
        isFinished = true
        window?.destroy()
        window = nil
        importSessions[ObjectIdentifier(self)] = nil
        onFinish(chosen)
    }
}
