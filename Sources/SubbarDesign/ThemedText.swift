import SwiftUI

extension View {
    package func themedText(size: CGFloat, weight: Font.Weight = .regular) -> some View {
        modifier(ThemedText(role: .text, size: size, weight: weight))
    }

    package func themedTitle(size: CGFloat) -> some View {
        modifier(ThemedText(role: .title, size: size, weight: .semibold))
    }

    package func themedFigure(size: CGFloat, weight: Font.Weight = .semibold) -> some View {
        modifier(ThemedText(role: .figure, size: size, weight: weight))
    }
}

private struct ThemedText: ViewModifier {
    enum Role { case text, title, figure }

    let role: Role
    let size: CGFloat
    let weight: Font.Weight

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content.font(font).tracking(palette.isSerif && role == .title ? size * -0.02 : 0)
    }

    private var font: Font {
        guard palette.isSerif else {
            let font = Font.system(size: size, weight: weight)
            return role == .text ? font : font.monospacedDigit()
        }
        return switch role {
        case .text: Typeface.text(size * 1.05, weight: weight)
        case .title: Typeface.display(size * 1.12, weight: weight)
        case .figure: Typeface.figure(size * 0.93, weight: weight == .semibold ? .medium : weight)
        }
    }
}
