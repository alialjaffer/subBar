import SubbarDesign
import SwiftUI

struct FieldNote: View {
    private let text: String
    private let color: Color?

    @Environment(\.palette) private var palette

    init(_ text: String, color: Color? = nil) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .themedText(size: 10.5)
            .foregroundStyle(color ?? palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
