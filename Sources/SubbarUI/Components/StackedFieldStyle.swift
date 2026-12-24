import SubbarDesign
import SwiftUI

struct StackedFieldStyle: LabeledContentStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            configuration.label.themedLabel(size: 11.5).foregroundStyle(palette.secondaryText)
            configuration.content.labelsHidden()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
