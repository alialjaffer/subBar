import SubbarCore
import SubbarDesign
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
                VStack(spacing: 10) {
                    ForEach(model.themes) { theme in
                        ThemeSwatch(
                            theme: theme, isSelected: theme.id == model.selected?.id,
                            onSelect: { model.select(theme) },
                            onHover: { $0 ? model.preview(theme) : model.endPreview(of: theme) },
                            onRemove: theme.origin == .custom ? { model.remove(theme) } : nil,
                            onShowFile: { model.showInFinder(theme) })
                    }
                }
                .padding(1)
            }
            .scrollIndicators(.never)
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
            Button("Add theme…", action: model.chooseThemeFile).buttonStyle(PillButtonStyle())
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
    let onShowFile: () -> Void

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
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover(perform: onHover)
        .contextMenu {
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
        .background(alignment: .topTrailing) {
            PaintedSky(progress: 0.75).frame(height: 44)
        }
        .background(Paper())
        .clipShape(palette.shape(10))
    }
}
