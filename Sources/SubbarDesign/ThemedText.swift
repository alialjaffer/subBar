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
        content
            .font(role == .text ? font : font.monospacedDigit())
            .tracking(role == .title && family == "Fraunces" ? size * -0.02 : 0)
    }

    private var family: String {
        switch role {
        case .text: palette.style.fonts.text
        case .title: palette.style.fonts.titles
        case .figure: palette.style.fonts.numbers
        }
    }

    private var font: Font {
        Typeface.font(family, size: size * palette.style.textScale * opticalScale, weight: weight, isTitle: role == .title)
    }

    private var opticalScale: CGFloat {
        switch family {
        case "Fraunces": 1.12
        case "Karla": 1.05
        case "Spline Sans Mono", "Monospaced": 0.93
        default: 1
        }
    }
}
