import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct ThemeSidebar: View {
    static let width: CGFloat = 156

    let onClose: () -> Void

    @Environment(ThemeModel.self) private var model
    @AppStorage(PreferenceKey.iconsFollowTheme) private var iconsFollowTheme = false
    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Themes").themedTitle(size: 15)
                Spacer()
                IconButton(label: "Close themes", systemImage: "xmark", action: onClose)
            }
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(model.themes) { theme in
                        ThemeSwatch(
                            theme: theme, isSelected: theme.id == model.selected?.id,
                            onSelect: { model.select(theme) },
                            onHover: { model.hoverChanged(over: theme, isInside: $0) },
                            onRemove: theme.origin == .custom ? { model.remove(theme) } : nil,
                            onExport: { model.export(theme) },
                            onShowFile: { model.showInFinder(theme) })
                    }
                }
            }
            .scrollIndicators(.never)
            .padding(.horizontal, -6)
            if let message = model.errorMessage {
                Text(message)
                    .themedText(size: 11)
                    .foregroundStyle(palette.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ToggleRow(label: "Subscription icons follow theme", isOn: $iconsFollowTheme)
            Button {
                if let theme = model.selected { model.startEditing(theme, in: colorScheme == .dark ? .dark : .light) }
            } label: {
                Text("Customize").frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
            HStack(spacing: 6) {
                Button("Add…", action: model.chooseThemeFile).help("Add a theme file")
                ShareButton(label: "Share…") {
                    model.selected.flatMap(model.fileToShare)
                } onSave: {
                    if let theme = model.selected { model.export(theme) }
                }
                .help("Send this theme to somebody, or save it as a file")
            }
            .buttonStyle(PillButtonStyle())
        }
        .padding(14)
        .frame(width: Self.width)
        .dropDestination(for: URL.self) { files, _ in
            files.forEach(model.add)
            return !files.isEmpty
        }
        .onDisappear { model.endPreview() }
    }
}

private struct ThemeSwatch: View {
    let theme: Theme
    let isSelected: Bool
    let onSelect: () -> Void
    let onHover: (Bool) -> Void
    let onRemove: (() -> Void)?
    let onExport: () -> Void
    let onShowFile: () -> Void

    @State private var isHovered = false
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
                    .themedText(size: 11, weight: isSelected ? .semibold : .regular)
                    .foregroundStyle(isSelected ? palette.text : palette.secondaryText)
                    .lineLimit(1)
            }
            .padding(6)
            .background(palette.control.opacity(isHovered ? 1 : 0), in: palette.shape(14))
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .animation(Motion.fade, value: isHovered)
        .onHover { isInside in
            isHovered = isInside
            onHover(isInside)
        }
        .contextMenu {
            Button("Save as File…", action: onExport)
            if let onRemove {
                Button("Show in Finder", action: onShowFile)
                Button("Remove theme", role: .destructive, action: onRemove)
            }
        }
        .accessibilityLabel(theme.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var colors: Palette {
        Palette(theme, colorScheme == .dark ? .dark : .light)
    }
}

private struct ThemePreview: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Capsule().fill(palette.text).frame(width: 44, height: 7)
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
        .background(Paper())
        .clipShape(palette.shape(10))
    }
}
