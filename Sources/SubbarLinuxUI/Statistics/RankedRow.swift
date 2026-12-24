import GtkKit
import SubbarLinuxStyle

@MainActor
func rankedRow(
    title: String, value: String, detail: String?, fraction: Double, isFirst: Bool,
    icon: Widget, palette: LinuxPalette
) -> Widget {
    var header: [Widget] = [Label(title).css("text-12-5-semibold").ellipsize(.end).xalign(0)]
    if let detail {
        header.append(Label(detail).css("figure-11-regular", "secondary"))
    }
    header.append(Box(.horizontal).hexpand())
    header.append(Label(value).css("figure-12"))
    let body = Box(.vertical, spacing: 5, children: [
        Box(.horizontal, spacing: 6, children: header),
        rankedProgress(fraction: fraction, isFirst: isFirst, palette: palette),
    ])
    .hexpand()
    return Box(.horizontal, spacing: 10, children: [icon, body])
}
