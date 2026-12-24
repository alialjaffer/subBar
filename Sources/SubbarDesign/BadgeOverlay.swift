import SwiftUI

package struct BadgeOverlay: ViewModifier {
    private let text: String?
    private let iconSize: CGFloat

    @Environment(\.palette) private var palette

    package init(text: String?, iconSize: CGFloat) {
        self.text = text
        self.iconSize = iconSize
    }

    package func body(content: Content) -> some View {
        content.overlay(alignment: .topTrailing) {
            if let text, !text.isEmpty {
                Text(text)
                    .themedText(size: fontSize, weight: .bold)
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(palette.highlightText)
                    .padding(.horizontal, fontSize * 0.45)
                    .frame(minWidth: fontSize * 1.6, minHeight: fontSize * 1.6)
                    .background(palette.highlight, in: palette.shape(100))
                    .overlay(palette.shape(100).strokeBorder(palette.background, lineWidth: 1))
                    .offset(x: fontSize * 0.85, y: fontSize * -0.65)
            }
        }
    }

    private var fontSize: CGFloat { max(7, iconSize * 0.24) }
}
