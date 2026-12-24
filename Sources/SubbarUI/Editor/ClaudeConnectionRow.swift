import SubbarCore
import SwiftUI

struct ClaudeConnectionRow: View {
    let location: String?

    @State private var connection = ClaudeCodeInstall.Connection.disconnected
    @State private var errorMessage: String?
    @Environment(\.palette) private var palette

    var body: some View {
        HStack {
            Text(errorMessage ?? status)
                .font(.system(size: 10.5))
                .foregroundStyle(errorMessage == nil ? palette.secondaryText : palette.critical)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            if connection == .disconnected {
                Button("Connect", action: connect).buttonStyle(PillButtonStyle())
            }
        }
        .onChange(of: location, initial: true) {
            errorMessage = nil
            connection = install.connection
        }
    }

    private var install: ClaudeCodeInstall { ClaudeCodeInstall(location: location) }

    private var status: String {
        switch connection {
        case .connected: "Connected. Limits update while you use Claude Code."
        case .disconnected: "Adds a status line to Claude Code that shares its limits with Subbar."
        case .otherStatusLine:
            ClaudeCodeInstall.ConnectionError.otherStatusLine.localizedDescription
        case .unreadableSettings:
            ClaudeCodeInstall.ConnectionError.unreadableSettings.localizedDescription
        }
    }

    private func connect() {
        do {
            try install.connect(bundledHelper: ClaudeHelper.bundled)
        } catch {
            errorMessage = error.localizedDescription
        }
        connection = install.connection
    }
}
