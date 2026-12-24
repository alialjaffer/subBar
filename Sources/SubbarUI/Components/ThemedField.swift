import SubbarDesign
import SwiftUI

extension View {
    func themedField(height: CGFloat = 28, isFocused: Bool = false) -> some View {
        modifier(ThemedField(height: height, isFocused: isFocused))
    }
}

private struct ThemedField: ViewModifier {
    let height: CGFloat
    let isFocused: Bool

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .padding(.horizontal, 11)
            .frame(height: height)
            .background(palette.control, in: palette.shape(9))
            .overlay(palette.shape(9).strokeBorder(isFocused ? palette.accent : palette.border, lineWidth: isFocused ? 1.5 : 1))
            .animation(Motion.quick, value: isFocused)
    }
}
