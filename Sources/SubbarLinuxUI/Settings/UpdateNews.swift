import GtkKit

@MainActor
func updateNews(version: String?, changes: [String]) -> Widget {
    let shown = changes.prefix(4)
    var lines: [Widget] = [Label("New in \(version ?? "this update")").css("text-12-semibold").xalign(0)]
    for change in shown {
        lines.append(Label(change).css("text-11", "secondary").wrap().ellipsize(.end).lines(2).xalign(0))
    }
    if changes.count > shown.count {
        lines.append(Label("and \(changes.count - shown.count) more").css("text-11", "muted").xalign(0))
    }
    let padded = Box(.vertical, spacing: 5, children: lines).margin(10)
    return Box(.vertical, children: [padded]).css("card")
}
