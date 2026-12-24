import SubbarDesign
import SwiftUI

struct ToggleRow: View {
    let label: String
    @Binding var isOn: Bool

    @Environment(\.palette) private var palette

    var body: some View {
        HStack {
            Text(label).font(.system(size: 12.5)).foregroundStyle(palette.text)
            Spacer()
            Toggle(label, isOn: $isOn).toggleStyle(ThemedToggleStyle()).labelsHidden()
        }
    }
}
