import SubbarCore
import SubbarDesign
import SwiftUI
import UniformTypeIdentifiers

struct ThemePicker: View {
    @Environment(ThemeModel.self) private var model
    @Environment(\.palette) private var palette

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Theme").font(.system(size: 12)).foregroundStyle(palette.secondaryText)
                Spacer()
                Button("Add theme…", action: chooseFile).buttonStyle(PillButtonStyle())
            }
            if let message = model.errorMessage {
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(model.themes) { theme in
                        ThemeSwatch(
                            theme: theme, isSelected: theme.id == model.current?.id,
                            onSelect: { model.select(theme) },
                            onRemove: theme.origin == .custom ? { model.remove(theme) } : nil)
                    }
                }
                .padding(2)
            }
            .scrollIndicators(.automatic)
        }
        .dropDestination(for: URL.self) { files, _ in
            files.forEach(model.add)
            return !files.isEmpty
        }
    }

    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.message = "Choose a Subbar theme file"
        NSApplication.shared.activate()
        panel.begin { response in
            guard response == .OK, let file = panel.url else { return }
            model.add(from: file)
        }
    }
}

private struct ThemeSwatch: View {
    let theme: Theme
    let isSelected: Bool
    let onSelect: () -> Void
    let onRemove: (() -> Void)?

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 4) {
                preview
                Text(theme.name).font(.system(size: 10.5, weight: .medium)).lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            if let onRemove { Button("Remove theme", role: .destructive, action: onRemove) }
        }
        .help(onRemove == nil ? theme.name : "\(theme.name). Right-click to remove.")
        .accessibilityLabel(theme.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var preview: some View {
        let colors = Palette(theme.colors(for: colorScheme == .dark ? .dark : .light))
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return VStack(alignment: .leading, spacing: 5) {
            Capsule().fill(colors.text).frame(width: 34, height: 5)
            Capsule().fill(colors.secondaryText).frame(width: 22, height: 4)
            HStack(spacing: 4) {
                ForEach([colors.accent, colors.good, colors.warning, colors.critical], id: \.self) { color in
                    Circle().fill(color).frame(width: 9, height: 9)
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(colors.card, in: .rect(cornerRadius: 7))
        .padding(5)
        .background(colors.background, in: shape)
        .overlay(shape.strokeBorder(isSelected ? palette.accent : colors.border, lineWidth: isSelected ? 2 : 1))
    }
}
