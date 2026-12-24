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
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var height: CGFloat = 30

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .themedLabel(size: 13, weight: .semibold)
            .foregroundStyle(palette.accentText)
            .padding(.horizontal, 16)
            .frame(height: height)
            .background(palette.accent, in: palette.shape(8))
            .offset(x: isSunk(configuration) ? depth : 0, y: isSunk(configuration) ? depth : 0)
            .background {
                if palette.isPoster {
                    palette.shape(8).fill(palette.outline ?? palette.border).offset(x: depth, y: depth)
                }
            }
            .opacity(isEnabled ? 1 : 0.35)
            .scaleEffect(configuration.isPressed && !palette.isPoster ? 0.97 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }

    private var depth: CGFloat { 3 }

    private func isSunk(_ configuration: Configuration) -> Bool {
        palette.isPoster && configuration.isPressed
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var height: CGFloat = 30

    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .themedLabel(size: 13, weight: .medium)
            .foregroundStyle(configuration.role == .destructive ? palette.critical : palette.text)
            .padding(.horizontal, 14)
            .frame(height: height)
            .background(palette.control, in: palette.shape(8))
            .overlay(palette.shape(8).strokeBorder(palette.border, lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}
