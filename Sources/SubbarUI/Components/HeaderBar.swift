import SubbarDesign
import SwiftUI

struct HeaderBar<Leading: View, Trailing: View>: View {
    let title: String
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            if palette.horizon == nil { titleText }
            HStack(spacing: 6) {
                leading
                if palette.horizon != nil { titleText.padding(.leading, 4) }
                Spacer()
                trailing
            }
        }
        .padding(.horizontal, Metrics.margin - 6)
        .padding(.top, 14)
    }

    private var titleText: some View {
        Text(title).themedLabel(size: 15, weight: .semibold)
    }
}

struct IconButton: View {
    let label: String
    let systemImage: String
    let action: () -> Void

    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isHovered ? palette.text : palette.secondaryText)
                .frame(width: 28, height: 28)
                .background { chrome }
                .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.88))
        .onHover { isHovered = $0 }
        .help(label)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private var chrome: some View {
        if palette.style.corners == .square {
            palette.shape(4).fill(isHovered ? palette.control : palette.background)
                .overlay(palette.shape(4).strokeBorder(isHovered ? palette.accent : palette.border, lineWidth: 1))
        } else {
            Circle().fill(isHovered ? palette.control : .clear)
        }
    }
}
