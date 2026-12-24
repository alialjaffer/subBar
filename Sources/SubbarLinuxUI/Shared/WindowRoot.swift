import GtkKit
import SubbarLinuxStyle

@MainActor
public func themedRoot(_ content: Widget) -> Box {
    Box(.vertical, children: [content]).css("subbar-root")
}

@MainActor
public func themedWindow(title: String, palette: LinuxPalette, content: Widget) -> Window {
    Window(title: title)
        .css("subbar-window", "backdrop-\(palette.style.backdrop.rawValue)")
        .content(themedRoot(content))
}
