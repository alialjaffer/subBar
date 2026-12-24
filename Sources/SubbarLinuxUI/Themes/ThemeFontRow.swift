import GtkKit
import SubbarLinuxStyle

@MainActor
public final class ThemeFontRow: Box {
    private let read: @MainActor () -> String
    private let write: @MainActor (String) -> Void
    private let drawer = Box(.vertical, spacing: 6)
    private var button: Button?
    private var isOpen = false

    public init(
        title: String,
        read: @escaping @MainActor () -> String,
        write: @escaping @MainActor (String) -> Void
    ) {
        self.read = read
        self.write = write
        super.init(.vertical, spacing: 6)
        let familyLabel = Label(read()).css("text-13-medium").ellipsize(.end).xalign(0).hexpand()
        let caret = Icon(IconName.chevronDown.resourceName, pixelSize: 9).css("secondary")
        let toggleButton = Button(child: Box(.horizontal, spacing: 6, children: [familyLabel, caret])) { [weak self] in
            self?.toggle()
        }
        .css("dropdown-button")
        .accessibleLabel(title)
        toggleButton.bind { [weak familyLabel, read] _ in
            familyLabel?.setText(read())
        }
        button = toggleButton
        _ = append(themeCaption(title))
        _ = append(toggleButton)
        _ = append(drawer)
        drawer.visible(false)
    }

    private func toggle() {
        isOpen.toggle()
        button?.cssClass("open", enabled: isOpen)
        drawer.removeAll()
        drawer.visible(isOpen)
        guard isOpen else { return }
        let list = ThemeFontList(families: ThemeFontFamilies.all, selected: read, onSelect: write)
        _ = drawer.append(list)
    }
}
