import GtkKit

@MainActor
public func sidePanelFrame(width: Int, _ child: Widget) -> Box {
    Box(.vertical, children: [child])
        .css("side-panel")
        .sizeRequest(width: width)
        .vexpand()
}
