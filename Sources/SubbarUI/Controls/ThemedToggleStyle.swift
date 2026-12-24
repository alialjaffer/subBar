import SubbarDesign
import SwiftUI

struct ThemedToggleStyle: ToggleStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            palette.shape(12)
                .fill(configuration.isOn ? palette.highlight : palette.control)
                .overlay(palette.shape(12).strokeBorder(palette.border, lineWidth: configuration.isOn ? 0 : 1))
                .frame(width: 38, height: 22)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    palette.shape(9)
                        .fill(configuration.isOn ? palette.highlightText : palette.secondaryText)
                        .frame(width: 16, height: 16)
                        .padding(3)
                }
        }
        .buttonStyle(PressableStyle())
        .animation(Motion.quick, value: configuration.isOn)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}
