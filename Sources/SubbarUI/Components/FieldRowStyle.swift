import SubbarDesign
import SwiftUI

struct FieldRowStyle: LabeledContentStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
                .font(.system(size: 12))
                .foregroundStyle(palette.secondaryText)
                .frame(width: 96, alignment: .leading)
            configuration.content
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
