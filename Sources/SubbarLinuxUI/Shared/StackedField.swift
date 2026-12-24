import GtkKit

@MainActor
public func stackedField(_ caption: String, _ field: Widget) -> Box {
    Box(.vertical, spacing: 6, children: [Label(caption).css("text-11-5", "secondary").xalign(0), field])
        .align(horizontal: .fill)
}
