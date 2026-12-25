import AppKit
import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct DetectedAccountsView: View {
    let today: CalendarDay
    let onAdded: () -> Void
    let onClose: () -> Void

    @State private var accounts: DetectedAccounts
    @Environment(\.palette) private var palette

    init(
        store: SubscriptionStore, currency: String, today: CalendarDay,
        onAdded: @escaping () -> Void, onClose: @escaping () -> Void
    ) {
        self.today = today
        self.onAdded = onAdded
        self.onClose = onClose
        _accounts = State(
            initialValue: DetectedAccounts(
                store: store, currency: currency, search: AccountSearch(secrets: KeychainStore()),
                connect: { try ClaudeCodeInstall(location: $0).connect(bundledHelper: ClaudeHelper.bundled) }))
    }

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: "AI tools on this Mac") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
            }
            if let rows = accounts.rows {
                list(rows)
                addButton
            } else {
                ProgressView().controlSize(.small).frame(maxWidth: .infinity, minHeight: 320)
            }
        }
        .task { await accounts.start() }
    }

    private func list(_ rows: [DetectedAccounts.Row]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                if rows.isEmpty {
                    Text("Sign in to an AI tool on this Mac, and it shows here with its limits.")
                        .themedText(size: 12)
                        .foregroundStyle(palette.secondaryText)
                        .padding(.horizontal, 8)
                }
                ForEach(rows) { row in
                    AccountRow(row: row) {
                        accounts.toggle(row.id)
                        Haptics.tick()
                    }
                }
                if let message = accounts.message {
                    FieldNote(message, color: palette.critical).padding(.horizontal, 8).padding(.top, 8)
                }
                Button("Look in another folder…", action: chooseFolder)
                    .buttonStyle(PillButtonStyle())
                    .help("For a Claude Code or Codex account in its own folder")
                    .padding(.horizontal, 8)
                    .padding(.top, 10)
            }
            .padding(.horizontal, Metrics.margin - 8)
            .padding(.vertical, 16)
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
    }

    private var addButton: some View {
        let count = accounts.selectedCount
        return Button {
            Haptics.tick()
            if accounts.addSelected(on: today) { onAdded() }
        } label: {
            Text(count == 1 ? "Add 1 account" : "Add \(count) accounts").frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryButtonStyle(height: 38))
        .keyboardShortcut(.defaultAction)
        .disabled(count == 0)
        .padding(.horizontal, Metrics.margin)
        .padding(.vertical, 14)
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.showsHiddenFiles = true
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        panel.prompt = "Look here"
        NSApp.activate()
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        Task { await accounts.look(in: folder) }
    }
}

private struct AccountRow: View {
    let row: DetectedAccounts.Row
    let onToggle: () -> Void

    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        let profile = row.found.provider.profile
        Button(action: onToggle) {
            HStack(spacing: 12) {
                SubscriptionIcon(name: profile.planName, appID: profile.appID, badge: row.found.badge, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(profile.planName).themedText(size: 13, weight: .semibold)
                    if let name = row.found.name {
                        Text(name).themedText(size: 11).foregroundStyle(palette.secondaryText).truncationMode(.middle)
                    }
                }
                Spacer()
                if let note = row.note {
                    Text(note).themedText(size: 11).foregroundStyle(palette.secondaryText)
                }
                if row.canAdd {
                    Image(systemName: row.isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 16))
                        .foregroundStyle(row.isSelected ? palette.accent : palette.mutedText)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .lineLimit(1)
            .opacity(row.canAdd ? 1 : 0.55)
            .padding(.horizontal, 8)
            .frame(height: 48)
            .background(palette.control.opacity(isHovered && row.canAdd ? 1 : 0), in: palette.shape(10))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!row.canAdd)
        .onHover { isHovered = $0 }
        .animation(Motion.fade, value: isHovered)
        .accessibilityAddTraits(row.isSelected ? .isSelected : [])
    }
}
