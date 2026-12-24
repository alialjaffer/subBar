import GtkKit

@MainActor
func dayBadge(_ day: Int, isPaid: Bool, inverted: Bool, good: RGBA) -> Widget {
    var children: [Widget] = []
    if isPaid {
        children.append(checkMark(size: 6.5, color: good))
    }
    children.append(Label(String(day)).css("text-8-5-semibold"))
    var classes = ["day-badge"]
    if inverted { classes.append("inverted") }
    return Box(.horizontal, spacing: 2, children: children)
        .cssClasses(classes)
        .margin(top: 0, leading: 0, bottom: 0, trailing: 0)
}
