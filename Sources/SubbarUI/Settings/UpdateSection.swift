import SubbarDesign
import SwiftUI

struct UpdateSection: View {
    private static let shownChanges = 4

    @Environment(UpdateModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 10) {
            if model.isAvailable, model.activity != .installing { news }
            if let message = model.message {
                Text(message)
                    .themedText(size: 11)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            action
            Text("Version \(version)").themedText(size: 11).foregroundStyle(palette.secondaryText)
        }
        .animation(Motion.quick, value: model.activity)
        .animation(Motion.quick, value: model.changes)
        .animation(Motion.quick, value: model.message)
    }

    private var news: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("New in this update").themedText(size: 12, weight: .semibold)
            ForEach(Array(model.changes.prefix(Self.shownChanges).enumerated()), id: \.offset) { _, change in
                Text(change).themedText(size: 11).foregroundStyle(palette.secondaryText).lineLimit(2)
            }
            if model.changes.count > Self.shownChanges {
                Text("and \(model.changes.count - Self.shownChanges) more")
                    .themedText(size: 11)
                    .foregroundStyle(palette.mutedText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(palette.control, in: palette.shape(10))
    }

    @ViewBuilder
    private var action: some View {
        if model.activity == .installing {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Building the update. Subbar restarts when it is ready.")
                    .themedText(size: 11)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else if model.isAvailable {
            Button { Task { await model.install() } } label: {
                Text("Update and restart").frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
        } else if model.canUpdate {
            Button(model.activity == .checking ? "Checking…" : "Check for updates") { Task { await model.check() } }
                .buttonStyle(PillButtonStyle())
                .disabled(model.activity == .checking)
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}
