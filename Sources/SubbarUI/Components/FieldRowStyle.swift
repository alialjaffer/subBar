import SubbarDesign
import SwiftUI

struct FieldRowStyle: LabeledContentStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
                .themedLabel(size: 12)
                .foregroundStyle(palette.secondaryText)
                .frame(width: 104, alignment: .leading)
            configuration.content
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
