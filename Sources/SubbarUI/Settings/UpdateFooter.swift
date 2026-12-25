import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct UpdateFooter: View {
    private static let captionHeight: CGFloat = 16

    @Environment(UpdateModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 6) {
            if let control = model.control { button(for: control) }
            caption.frame(height: Self.captionHeight)
            if let page = URL(string: Changelog.page) {
                Link(destination: page) { linkLabel("Changelog") }
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .onDisappear(perform: model.closeCard)
    }

    @ViewBuilder
    private func button(for control: UpdateModel.Control) -> some View {
        let button = Button { Task { await model.perform(control) } } label: {
            HStack(spacing: 8) {
                if control == .installing { ProgressView().controlSize(.small) }
                Text(control.title)
            }
            .frame(maxWidth: .infinity)
        }
        .disabled(!control.isEnabled)
        if case .install = control {
            button.buttonStyle(PrimaryButtonStyle())
        } else {
            button.buttonStyle(SecondaryButtonStyle())
        }
    }

    @ViewBuilder
    private var caption: some View {
        switch model.caption {
        case .version:
            HStack(spacing: 8) {
                captionText("Version \(version)")
                if model.offersNews {
                    Button(action: model.toggleNews) { linkLabel("What's new") }
                        .buttonStyle(.plain)
                        .foregroundStyle(palette.text)
                }
            }
        case .current:
            PassingMessage(text: "You have the latest version.", onDismiss: model.forgetConfirmation)
        case .restarting:
            captionText("subBar restarts when it is ready.")
        }
    }

    private func captionText(_ text: String) -> some View {
        Text(text)
            .themedText(size: 11)
            .foregroundStyle(palette.secondaryText)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }

    private func linkLabel(_ text: String) -> some View {
        Text(text).themedText(size: 11).underline().contentShape(.rect)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}
