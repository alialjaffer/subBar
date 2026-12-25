import SubbarDesign
import SubbarState
import SwiftUI

struct UpdateCard: View {
    let card: UpdateModel.Card
    let onClose: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch card {
            case .news(let title, let changes, let hidden):
                Text(title).themedText(size: 12, weight: .semibold)
                ForEach(Array(changes.enumerated()), id: \.offset) { line($1) }
                if hidden > 0 { line("and \(hidden) more") }
            case .problem(let text):
                line(text)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(palette.card, in: palette.shape(12))
        .overlay(palette.shape(12).strokeBorder(palette.border, lineWidth: 1))
        .shadow(color: palette.shadow.opacity(0.18), radius: 12, y: 4)
        .contentShape(.rect)
        .onTapGesture(perform: onClose)
        .help("Click to close")
        .accessibilityAction(.default, onClose)
        .padding(.horizontal, 10)
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .themedText(size: 11)
            .foregroundStyle(palette.secondaryText)
            .lineLimit(4)
            .fixedSize(horizontal: false, vertical: true)
    }
}
