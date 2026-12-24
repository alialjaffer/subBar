import SwiftUI

struct FieldRowStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .leading)
            configuration.content
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
