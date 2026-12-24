import SubbarDesign
import SwiftUI

struct HeaderBar<Leading: View, Trailing: View>: View {
    var title: String?
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ZStack {
            if let title { Text(title).themedTitle(size: 15) }
            HStack(spacing: 6) {
                leading
                Spacer()
                trailing
            }
        }
        .padding(.horizontal, Metrics.margin - 6)
        .padding(.top, 14)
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
                .background(isHovered ? palette.control : .clear, in: palette.shape(14))
                .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.88))
        .onHover { isHovered = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}
