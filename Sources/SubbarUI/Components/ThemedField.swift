import SubbarDesign
import SwiftUI

extension View {
    func themedField() -> some View {
        modifier(ThemedField())
    }
}

private struct ThemedField: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(.system(size: 12.5))
            .padding(.horizontal, 8)
            .frame(height: 24)
            .background(palette.control, in: palette.shape(6))
            .overlay(palette.shape(6).strokeBorder(palette.border, lineWidth: 1))
    }
}
