import SubbarDesign
import SwiftUI

struct SegmentedChoice<Value: Hashable>: View {
    let options: [(value: Value, label: String)]
    @Binding var selection: Value

    @Namespace private var namespace
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.label)
                        .themedText(size: 12, weight: .medium)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(isSelected ? palette.highlightText : palette.secondaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background {
                            if isSelected {
                                palette.shape(8).fill(palette.highlight)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                }
                .buttonStyle(PressableStyle(scale: 0.97))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(palette.control, in: palette.shape(11))
        .overlay(palette.shape(11).strokeBorder(palette.border, lineWidth: 1))
        .animation(Motion.quick, value: selection)
    }
}
