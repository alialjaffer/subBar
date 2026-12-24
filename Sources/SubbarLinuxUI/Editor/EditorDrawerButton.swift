import GtkKit
import SubbarLinuxStyle

@MainActor
func editorDrawerButton(
    label: String,
    text: @escaping @MainActor () -> String,
    isOpen: @escaping @MainActor () -> Bool,
    action: @escaping @MainActor () -> Void
) -> Button {
    let title = Label("").css("text-13-medium").ellipsize(.end).xalign(0).hexpand()
    let chevron = RotatedScaled(Icon(IconName.chevronDown.resourceName, pixelSize: 9).css("secondary")).align(vertical: .center)
    let content = Box(.horizontal, spacing: 6, children: [title, chevron]).align(vertical: .center)
    let button = Button(child: content, onClick: action)
        .css("dropdown-button")
        .sizeRequest(height: 34)
        .hexpand()
        .accessibleLabel(label)
    title.bind { [weak title] _ in title?.setText(text()) }
    button.bind { [weak button] _ in
        guard let button else { return }
        let open = isOpen()
        EditorCSS.set("open", on: button, open)
        chevron.setTransform(angleDegrees: open ? 180 : 0, scale: 1)
    }
    return button
}
