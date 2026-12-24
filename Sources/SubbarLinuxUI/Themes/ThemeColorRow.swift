import CGtk
import GtkKit
import SubbarCore
import SubbarState

@MainActor
public final class ThemeColorRow: Box {
    private let read: @MainActor () -> HexColor
    private let write: @MainActor (HexColor) -> Void
    private let border: @MainActor () -> HexColor
    private let drawer = Box(.vertical, spacing: 8)
    private var isOpen = false
    private var shownAppearance: Theme.Appearance?

    public init(
        label: String,
        read: @escaping @MainActor () -> HexColor,
        border: @escaping @MainActor () -> HexColor,
        write: @escaping @MainActor (HexColor) -> Void,
        appearance: @escaping @MainActor () -> Theme.Appearance
    ) {
        self.read = read
        self.write = write
        self.border = border
        super.init(.vertical, spacing: 8)
        let swatch = Canvas { [read, border] cr, width, height in
            ThemeChipDrawing.draw(cr, width: width, height: height, fill: read(), border: border())
        }
        .sizeRequest(width: 34, height: 20)
        let row = Button(child: Box(.horizontal, spacing: 8, children: [
            Label(label).css("text-12-5").xalign(0).hexpand(),
            swatch,
        ])) { [weak self] in self?.toggle() }
        .css("theme-row")
        .accessibleLabel(label)
        _ = append(row)
        _ = append(drawer)
        drawer.visible(false)
        swatch.bind { [weak swatch, read, border] _ in
            _ = read()
            _ = border()
            swatch?.redraw()
        }
        bind { [weak self] _ in
            let current = appearance()
            guard let self, self.shownAppearance != current else { return }
            self.shownAppearance = current
            Task { @MainActor in self.rebuildDrawer() }
        }
    }

    private func toggle() {
        isOpen.toggle()
        rebuildDrawer()
    }

    private func rebuildDrawer() {
        drawer.removeAll()
        drawer.visible(isOpen)
        guard isOpen else { return }
        _ = drawer.append(ThemeColorPicker(color: read()) { [write] color in write(color) })
    }
}
