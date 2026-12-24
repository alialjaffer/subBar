import SwiftUI

extension View {
    package func themedLabel(size: CGFloat, weight: Font.Weight = .regular) -> some View {
        modifier(ThemedLabel(size: size, weight: weight))
    }

    package func sectionTitle() -> some View {
        modifier(SectionTitle())
    }

    package func headline(size: CGFloat) -> some View {
        modifier(Headline(size: size))
    }
}

private struct ThemedLabel: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        if palette.isPoster, weight == .semibold {
            content
                .font(.system(size: size * 1.1, weight: .black).width(.condensed).italic())
                .textCase(.uppercase)
                .tracking(0.4)
        } else {
            content.font(.system(size: size, weight: weight))
        }
    }
}

private struct SectionTitle: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content
            .themedLabel(size: 16, weight: .semibold)
            .foregroundStyle(palette.isPoster ? palette.warning : palette.text)
    }
}

private struct Headline: ViewModifier {
    let size: CGFloat

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        if palette.isPoster {
            let offset = size / 18
            content
                .font(.system(size: size * 1.16, weight: .black).width(.condensed).italic())
                .foregroundStyle(palette.text)
                .shadow(color: palette.accent, radius: 0, x: offset, y: offset)
                .shadow(color: palette.outline ?? palette.good, radius: 0, x: -offset * 0.5, y: 0)
                .padding(.trailing, offset * 2)
        } else {
            content.font(.system(size: size, weight: .semibold)).foregroundStyle(palette.text)
        }
    }
}
