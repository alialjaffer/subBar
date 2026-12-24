import GtkKit
import SubbarLinuxStyle

@MainActor
public func errorBanner(message: String, onDismiss: @escaping @MainActor () -> Void) -> Box {
    let dismiss = Button(child: Icon(IconName.xmark.resourceName, pixelSize: 12), onClick: onDismiss)
        .css("banner-dismiss")
        .tooltip("Dismiss")
        .accessibleLabel("Dismiss")
    return Box(.horizontal, spacing: 8, children: [
        Icon(IconName.warning.resourceName, pixelSize: 16).css("banner-icon"),
        Label(message).css("text-11").wrap().xalign(0).hexpand(),
        dismiss,
    ])
    .css("banner")
    .accessibleLabel("Error: \(message)")
    .margin(10)
}
