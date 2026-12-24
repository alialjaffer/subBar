import SubbarDesign
import SwiftUI

struct DrawerButton: View {
    let text: String
    let isOpen: Bool
    let action: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(text).font(.system(size: 13, weight: .medium)).lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(palette.secondaryText)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
            }
            .padding(.horizontal, 11)
            .frame(height: 34)
            .background(palette.control, in: palette.shape(9))
            .overlay(palette.shape(9).strokeBorder(isOpen ? palette.accent : palette.border, lineWidth: 1))
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .animation(Motion.quick, value: isOpen)
    }
}
