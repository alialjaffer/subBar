import GtkKit
import SubbarLinuxStyle

@MainActor
public func iconButton(_ icon: IconName, label: String, action: @escaping @MainActor () -> Void) -> Button {
    Button(child: Icon(icon.resourceName, pixelSize: 14), onClick: action)
        .buttonRole(.icon)
        .tooltip(label)
        .accessibleLabel(label)
}
