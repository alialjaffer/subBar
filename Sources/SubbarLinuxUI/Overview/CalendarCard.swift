import CGtk
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func calendarCard(context: AppContext, actions: OverviewActions) -> Widget {
    let model = actions.model
    let palette = context.palette
    let style = palette?.style.calendar ?? .notebook
    let rings = palette?.style.rings ?? .metal
    let charges = context.store.subscriptions.charges(in: model.month)
    let body: Widget = style == .strip
        ? stripBody(context: context, actions: actions, charges: charges)
        : gridBody(context: context, actions: actions, charges: charges)
    let hasRings = style == .notebook && rings != .none
    let inner = Box(.vertical, spacing: 10, children: [monthBar(actions: actions), body])
        .margin(top: hasRings ? 20 : 12, leading: 14, bottom: 12, trailing: 14)
        .opacity(model.selectedDay == nil ? 1 : 0.4)
    let card = Box(.vertical, children: [inner]).css("card")
    guard style == .notebook else { return card }
    return notebookFrame(card, hasRings: hasRings, palette: palette)
}

@MainActor
private func monthBar(actions: OverviewActions) -> Widget {
    let model = actions.model
    let title = Button(child: Box(.horizontal, spacing: 4, children: [
        Label(model.month.name).css("title-16"),
        Label(String(model.month.year)).css("title-16", "secondary"),
    ])) {
        actions.model.show(actions.model.today.calendarMonth)
    }
    .css("day-cell")
    .tooltip("Go to the current month")
    .accessibleLabel("Go to the current month")
    return Box(.horizontal, spacing: 5, children: [
        title.hexpand().align(horizontal: .start),
        iconButton(.chevronLeft, label: "Previous month") { model.show(model.month.adding(months: -1)) },
        iconButton(.chevronRight, label: "Next month") { model.show(model.month.adding(months: 1)) },
    ])
    .margin(top: 0, leading: 5, bottom: 0, trailing: 0)
}

@MainActor
private func gridBody(context: AppContext, actions: OverviewActions, charges: [Charge]) -> Widget {
    Box(.vertical, spacing: 0, children: [
        weekdayRow(startingOn: context.preferences.firstWeekday), monthGrid(context: context, actions: actions, charges: charges)])
}

@MainActor
private func weekdayRow(startingOn firstWeekday: Int) -> Widget {
    let labels = WeekdayLabels.short(startingOn: firstWeekday).map { label in
        Label(label).css("text-10-5-medium", "muted").align(horizontal: .center).hexpand()
    }
    return Box(.horizontal, spacing: 0, children: labels)
}

@MainActor
private func stripBody(context: AppContext, actions: OverviewActions, charges: [Charge]) -> Widget {
    guard !charges.isEmpty else {
        return Label("No charges in \(actions.model.month.name)")
            .css("text-12", "secondary")
            .align(horizontal: .center, vertical: .center)
            .sizeRequest(height: 92)
    }
    let items = charges.map { stripItem($0, context: context, actions: actions) }
    let row = Box(.horizontal, spacing: 6, children: items)
    let area = ScrollArea(row, horizontal: true).sizeRequest(height: 92)
    if let next = charges.firstIndex(where: { !$0.isPaid(today: actions.model.today) }) {
        let target = items[next]
        area.onAppear { [weak area, actions] in
            area?.animate(duration: 0.1, onFrame: { _ in }, completion: { [weak area] in
                guard let area, gtk_widget_get_mapped(area.pointer) != 0, actions.claimStripScroll() else { return }
                area.scrollTo(target)
            })
        }
    }
    return area
}

@MainActor
private func notebookFrame(_ card: Widget, hasRings: Bool, palette: LinuxPalette?) -> Widget {
    let edgeOne = Box(.vertical).css("card-edge-1").vexpand().hexpand()
        .margin(top: 8, leading: 7, bottom: 0, trailing: 7)
    let edgeTwo = Box(.vertical).css("card-edge-2").vexpand().hexpand()
        .margin(top: 4, leading: 3, bottom: 4, trailing: 3)
    let pages = Grid(columnSpacing: 0, rowSpacing: 0)
        .attach(edgeOne, column: 0, row: 0)
        .attach(edgeTwo, column: 0, row: 0)
        .attach(card.margin(top: 0, leading: 0, bottom: 8, trailing: 0), column: 0, row: 0)
    guard hasRings else { return pages }
    let rings = bindingRings(palette: palette)
    return Overlay(child: pages.margin(top: 11, leading: 0, bottom: 0, trailing: 0), overlays: [rings])
}
