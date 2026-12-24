import SubbarCore
import SubbarDesign
import SwiftUI

struct FontRow: View {
    let label: String
    @Binding var family: String
    let isOpen: Bool
    let onToggle: () -> Void

    @State private var query = ""
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).themedText(size: 11.5).foregroundStyle(palette.secondaryText)
            DrawerButton(text: family, isOpen: isOpen, action: onToggle)
            if isOpen {
                TextField("Search fonts", text: $query, prompt: Text("Search fonts")).themedField()
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(families, id: \.self, content: row)
                    }
                }
                .frame(height: 168)
            }
        }
    }

    private func row(_ name: String) -> some View {
        Button { family = name } label: {
            Text(name)
                .font(Typeface.font(name, size: 13.5, weight: .regular))
                .foregroundStyle(name == family ? palette.highlightText : palette.text)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 27, alignment: .leading)
                .background(name == family ? palette.highlight : .clear, in: palette.shape(7))
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    private var families: [String] {
        let all = ThemeStyle.Fonts.builtIn + Typeface.installed.filter { !ThemeStyle.Fonts.builtIn.contains($0) }
        return query.isEmpty ? all : all.filter { $0.localizedCaseInsensitiveContains(query) }
    }
}
