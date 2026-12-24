import Foundation
import GtkKit
import SubbarCore

@MainActor
func editorClaudeRow(model: EditorModel, bundledHelper: URL) -> Widget {
    EditorClaudeConnection(model: model, bundledHelper: bundledHelper)
}

@MainActor
final class EditorClaudeConnection: Box {
    private let model: EditorModel
    private let bundledHelper: URL
    private let status = Label("").css("text-10-5", "secondary").wrap().xalign(0).hexpand()
    private let connect = Button("Connect").buttonRole(.pill).accessibleLabel("Connect Claude Code")
    private var errorMessage: String?
    private var hasLoaded = false
    private var loadedLocation: String?

    init(model: EditorModel, bundledHelper: URL) {
        self.model = model
        self.bundledHelper = bundledHelper
        super.init(.horizontal, spacing: 8)
        connect.onClick { [weak self] in self?.connectTapped() }
        append(status)
        append(connect)
        bind { [weak self] _ in self?.refresh() }
    }

    private var location: String? {
        model.read { $0.usageAccount?.location }
    }

    private func refresh() {
        let current = location
        if !hasLoaded || loadedLocation != current {
            hasLoaded = true
            loadedLocation = current
            errorMessage = nil
        }
        let connection = ClaudeCodeInstall(location: current).connection
        status.setText(errorMessage ?? message(for: connection))
        EditorCSS.set("critical-text", on: status, errorMessage != nil)
        _ = connect.visible(connection == .disconnected)
    }

    private func message(for connection: ClaudeCodeInstall.Connection) -> String {
        switch connection {
        case .connected: "Updates while you use Claude Code."
        case .disconnected: "Connecting adds a status line to Claude Code."
        case .otherStatusLine: ClaudeCodeInstall.ConnectionError.otherStatusLine.localizedDescription
        case .unreadableSettings: ClaudeCodeInstall.ConnectionError.unreadableSettings.localizedDescription
        }
    }

    private func connectTapped() {
        do {
            try ClaudeCodeInstall(location: location).connect(bundledHelper: bundledHelper)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        refresh()
    }
}
