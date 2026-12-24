import SubbarDesign
import SwiftUI

struct PassingMessage: View {
    private static let timeAway = Duration.seconds(3)

    let text: String
    let onDismiss: () -> Void

    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        Text(text)
            .themedText(size: 11)
            .foregroundStyle(palette.secondaryText)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
            .onTapGesture(perform: onDismiss)
            .onHover { isHovered = $0 }
            .task(id: isHovered) {
                guard !isHovered else { return }
                try? await Task.sleep(for: Self.timeAway)
                if !Task.isCancelled { onDismiss() }
            }
            .help("Click to dismiss")
            .accessibilityAction(.default, onDismiss)
    }
}
