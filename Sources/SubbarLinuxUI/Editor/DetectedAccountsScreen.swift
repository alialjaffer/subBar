import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
public final class DetectedAccountsScreen: Box {
    private let accounts: DetectedAccounts
    private let context: AppContext
    private let today: CalendarDay
    private let onAdded: @MainActor () -> Void
    private var search: Task<Void, Never>?

    public init(
        context: AppContext, search: AccountSearch, bundledHelper: URL, today: CalendarDay,
        onAdded: @escaping @MainActor () -> Void, onClose: @escaping @MainActor () -> Void
    ) {
        self.context = context
        self.today = today
        self.onAdded = onAdded
        accounts = DetectedAccounts(
            store: context.store, currency: context.currency.main, search: search,
            connect: { try ClaudeCodeInstall(location: $0).connect(bundledHelper: bundledHelper) })
        super.init(.vertical)
        append(headerBar(
            title: "AI tools on this computer", leading: [iconButton(.chevronLeft, label: "Back", action: onClose)],
            trailing: []))
        append(ScrollArea(Live { [weak self] () -> Widget in self?.list() ?? Box() }).vexpand())
        append(addButton())
        onKey("Escape") {
            onClose()
            return true
        }
        onDisappear { [weak self] in self?.search?.cancel() }
        let accounts = accounts
        let icons = context.icons
        self.search = Task { [weak self] in
            await accounts.start()
            _ = self
            let ids = Set(accounts.rows?.compactMap { $0.found.provider.profile.appID } ?? [])
            _ = await icons.load(ids)
        }
    }

    private func list() -> Widget {
        guard let rows = accounts.rows else {
            return Spinner().spinning().align(horizontal: .center, vertical: .center).sizeRequest(height: 320).vexpand()
        }
        var children: [Widget] = rows.map(row)
        if rows.isEmpty {
            children.append(
                Label("Sign in to an AI tool on this computer, and it shows here with its limits.")
                    .css("text-12", "secondary").wrap().xalign(0).margin(top: 0, leading: 8, bottom: 0, trailing: 8))
        }
        if let message = accounts.message {
            children.append(
                Label(message).css("text-11", "critical-text").wrap().xalign(0)
                    .margin(top: 8, leading: 8, bottom: 0, trailing: 8))
        }
        children.append(
            Button("Look in another folder…") { [weak self] in self?.chooseFolder() }
                .buttonRole(.pill)
                .tooltip("For a Claude Code or Codex account in its own folder")
                .align(horizontal: .start)
                .margin(top: 10, leading: 8, bottom: 0, trailing: 0))
        return Box(.vertical, spacing: 2, children: children)
            .margin(top: 16, leading: 14, bottom: 16, trailing: 14)
    }

    private func row(_ row: DetectedAccounts.Row) -> Widget {
        let profile = row.found.provider.profile
        let icon = SubscriptionIcon(
            name: profile.planName, image: profile.appID.flatMap { context.icons.image(for: $0, tint: context.iconTint) },
            badge: row.found.badge, size: 32, themed: context.preferences.iconsFollowTheme,
            roundness: context.palette?.style.iconRoundness ?? ThemeStyle().iconRoundness)
        var names: [Widget] = [Label(profile.planName).css("text-13-semibold").xalign(0)]
        if let name = row.found.name {
            names.append(Label(name).css("text-11", "secondary").ellipsize(.middle).xalign(0))
        }
        var children: [Widget] = [
            icon.align(vertical: .center),
            Box(.vertical, spacing: 1, children: names).align(vertical: .center).hexpand(),
        ]
        if let note = row.note { children.append(Label(note).css("text-11", "secondary")) }
        if row.canAdd {
            let mark = row.isSelected ? IconName.checkmarkCircleFill : IconName.circle
            children.append(Icon(mark.resourceName, pixelSize: 16).css(row.isSelected ? "accent-text" : "muted"))
        }
        let content = Box(.horizontal, spacing: 12, children: children).css("list-row").sizeRequest(height: 48)
        let state = row.note ?? (row.isSelected ? "selected" : "not selected")
        return Button(child: content) { [weak self] in self?.accounts.toggle(row.id) }
            .css("button-plain")
            .accessibleLabel([profile.planName, row.found.name, state].compactMap { $0 }.joined(separator: ", "))
            .sensitive(row.canAdd)
    }

    private func addButton() -> Widget {
        let button = Button("Add accounts") { [weak self] in self?.add() }
            .buttonRole(.primary)
            .sizeRequest(height: 38)
            .hexpand()
        let accounts = accounts
        button.bind { [weak button] _ in
            let count = accounts.selectedCount
            _ = button?.title(count == 1 ? "Add 1 account" : "Add \(count) accounts").sensitive(count > 0)
        }
        return Box(.vertical, children: [button]).margin(top: 14, leading: 22, bottom: 14, trailing: 22)
    }

    private func add() {
        if accounts.addSelected(on: today) { onAdded() }
    }

    private func chooseFolder() {
        Task { [weak self] in
            guard let folder = await Dialogs.openFolder(title: "Look in another folder") else { return }
            await self?.accounts.look(in: folder)
        }
    }
}
