import GtkKit

@MainActor
public func headerBar(title: String? = nil, leading: [Widget] = [], trailing: [Widget] = []) -> Grid {
    let start = Box(.horizontal, spacing: 6, children: leading).align(horizontal: .start).hexpand()
    let end = Box(.horizontal, spacing: 6, children: trailing).align(horizontal: .end).hexpand()
    let heading = Label(title ?? "").css("title-15").align(horizontal: .center)
    return Grid(columnSpacing: 0)
        .columnHomogeneous()
        .attach(start, column: 0, row: 0)
        .attach(heading, column: 1, row: 0)
        .attach(end, column: 2, row: 0)
        .margin(top: 14, leading: 16, bottom: 0, trailing: 16)
}
