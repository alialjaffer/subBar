import SubbarDesign
import SwiftUI

struct PillButtonStyle: ButtonStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .themedLabel(size: 11.5, weight: .medium)
            .foregroundStyle(palette.secondaryText)
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background(palette.control, in: palette.shape(100))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .themedLabel(size: 13, weight: .semibold)
            .foregroundStyle(palette.accentText)
            .padding(.horizontal, 16)
            .frame(height: 30)
            .background(palette.accent, in: palette.shape(8))
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.35)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .themedLabel(size: 13, weight: .medium)
            .foregroundStyle(configuration.role == .destructive ? palette.critical : palette.text)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background(palette.control, in: palette.shape(8))
            .overlay(palette.shape(8).strokeBorder(palette.border, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
