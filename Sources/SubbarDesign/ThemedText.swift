import SwiftUI

extension View {
    package func themedLabel(size: CGFloat, weight: Font.Weight = .regular) -> some View {
        modifier(ThemedLabel(size: size, weight: weight))
    }

    package func sectionTitle() -> some View {
        modifier(SectionTitle())
    }
}

private struct ThemedLabel: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        if palette.style.labels == .mono {
            content
                .font(.system(size: max(8.5, size * 0.88), weight: weight, design: .monospaced))
                .textCase(.uppercase)
                .tracking(0.8)
        } else {
            content.font(.system(size: size, weight: weight))
        }
    }
}

private struct SectionTitle: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        if palette.style.labels == .mono {
            content.themedLabel(size: 13, weight: .semibold).foregroundStyle(palette.accent)
        } else {
            content.font(.system(size: 16, weight: .semibold))
        }
    }
}
