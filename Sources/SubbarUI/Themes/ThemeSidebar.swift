import SubbarCore
import SubbarDesign
import SwiftUI
import UniformTypeIdentifiers

struct ThemeSidebar: View {
    static let width: CGFloat = 156

    let onClose: () -> Void

    @Environment(ThemeModel.self) private var model
    @AppStorage(PreferenceKey.iconsFollowTheme) private var iconsFollowTheme = false
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Themes").themedLabel(size: 13, weight: .semibold)
                Spacer()
                IconButton(label: "Close themes", systemImage: "xmark", action: onClose)
            }
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(model.themes) { theme in
                        ThemeSwatch(
                            theme: theme, isSelected: theme.id == model.selected?.id,
                            onSelect: { model.select(theme) },
                            onHover: { $0 ? model.preview(theme) : model.endPreview(of: theme) },
                            onRemove: theme.origin == .custom ? { model.remove(theme) } : nil)
                    }
                }
                .padding(1)
            }
            .scrollIndicators(.never)
            if let message = model.errorMessage {
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ToggleRow(label: "Subscription icons follow theme", isOn: $iconsFollowTheme)
            Button("Add theme…", action: chooseFile).buttonStyle(PillButtonStyle())
        }
        .padding(14)
        .frame(width: Self.width)
        .background(palette.card)
        .overlay(alignment: .trailing) { palette.border.frame(width: 1) }
        .dropDestination(for: URL.self) { files, _ in
            files.forEach(model.add)
            return !files.isEmpty
        }
        .onDisappear { model.endPreview() }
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
    let onHover: (Bool) -> Void
    let onRemove: (() -> Void)?

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 5) {
                ThemePreview().environment(\.palette, colors)
                    .overlay(
                        palette.shape(10).strokeBorder(
                            isSelected ? palette.accent : palette.border, lineWidth: isSelected ? 2 : 1))
                Text(theme.name)
                    .themedLabel(size: 11, weight: isSelected ? .semibold : .regular)
                    .foregroundStyle(isSelected ? palette.text : palette.secondaryText)
                    .lineLimit(1)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover(perform: onHover)
        .contextMenu {
            if let onRemove { Button("Remove theme", role: .destructive, action: onRemove) }
        }
        .accessibilityLabel(theme.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var colors: Palette {
        Palette(theme.colors(for: colorScheme == .dark ? .dark : .light), style: theme.style)
    }
}

private struct ThemePreview: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Capsule().fill(palette.isPoster ? palette.warning : palette.text).frame(width: 44, height: 7)
            HStack(spacing: 5) {
                ForEach([palette.accent, palette.good, palette.warning, palette.critical], id: \.self) { color in
                    palette.shape(5).fill(color).frame(width: 10, height: 10)
                }
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card, in: palette.shape(6))
            .overlay(palette.shape(6).strokeBorder(palette.border, lineWidth: 1))
        }
        .padding(9)
        .background(alignment: .topTrailing) {
            if palette.hasSunset { Sun().frame(width: 38, height: 38).offset(x: -10, y: 6) }
        }
        .background(DuskBackground())
        .clipShape(palette.shape(10))
    }
}
