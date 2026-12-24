import SubbarDesign
import SwiftUI

struct HeaderBar<Leading: View, Trailing: View>: View {
    let title: String
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ZStack {
            Text(title).font(.system(size: 15, weight: .semibold))
            HStack {
                leading
                Spacer()
                trailing
            }
        }
        .padding(.horizontal, Layout.margin - 6)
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
                .background(isHovered ? palette.control : .clear, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}
