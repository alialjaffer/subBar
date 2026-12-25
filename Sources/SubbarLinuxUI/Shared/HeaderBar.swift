import GtkKit

@MainActor
public func headerBar(title: String? = nil, leading: [Widget] = [], trailing: [Widget] = []) -> Widget {
    let bar = Box(.horizontal, children: [
        Box(.horizontal, spacing: 6, children: leading),
        Box().hexpand(),
        Box(.horizontal, spacing: 6, children: trailing),
    ])
    .sizeRequest(height: 28)
    guard let title else { return bar.margin(top: 14, leading: 16, bottom: 0, trailing: 16) }
    let label = Label(title).css("title-15").align(horizontal: .center, vertical: .center)
    return Overlay(child: bar, overlays: [label]).margin(top: 14, leading: 16, bottom: 0, trailing: 16)
}
