import SwiftUI

struct BadgeOverlay: ViewModifier {
    let text: String?
    let iconSize: CGFloat

    func body(content: Content) -> some View {
        content.overlay(alignment: .topTrailing) {
            if let text, !text.isEmpty {
                Text(text)
                    .font(.system(size: fontSize, weight: .bold))
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(Theme.primaryButtonLabel)
                    .padding(.horizontal, fontSize * 0.45)
                    .frame(minWidth: fontSize * 1.6, minHeight: fontSize * 1.6)
                    .background(Theme.primaryButton, in: .capsule)
                    .overlay(Capsule().strokeBorder(Theme.panel, lineWidth: 1))
                    .alignmentGuide(.top) { $0[VerticalAlignment.center] - iconSize * 0.06 }
                    .alignmentGuide(.trailing) { $0[HorizontalAlignment.center] + iconSize * 0.06 }
            }
        }
    }

    private var fontSize: CGFloat { max(7, iconSize * 0.24) }
}
