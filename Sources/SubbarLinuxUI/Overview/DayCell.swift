import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func dayCell(_ day: CalendarDay, charges: [Charge], context: AppContext, actions: OverviewActions) -> Widget {
    let model = actions.model
    let isToday = day == model.today
    let isSelected = day == model.selectedDay
    guard let primary = charges.first else {
        return emptyDayCell(day, isToday: isToday, isSelected: isSelected, isInMonth: day.calendarMonth == model.month, actions: actions)
    }
    let isPaid = charges.allSatisfy { $0.isPaid(today: model.today) }
    let names = charges.map(\.subscription.name).formatted(.list(type: .and))
    let tilt = context.palette?.style.iconTilt ?? 6
    let (stack, tile) = chargeIconStack(charges, tilt: tilt, context: context)
    if charges.count == 1, actions.pulse.take(primary) {
        playPaid(tile, tilt: tilt, paid: isPaid)
    }
    let badge = dayBadge(day.day, isPaid: isPaid, inverted: isToday || isSelected, good: context.palette?.good.rgba() ?? RGBA(hex: 0x30A46C))
    let content = Overlay(child: stack, overlays: [badge.align(horizontal: .end, vertical: .end)])
        .align(horizontal: .center, vertical: .center)
    let zoom = RotatedScaled(content).align(horizontal: .center, vertical: .center)
    let button = Button(child: zoom)
    let openCard: @MainActor () -> Void = { [weak button] in actions.open(day, charges: charges, from: button) }
    button.onClick {
        if charges.count == 1 {
            actions.togglePaid(primary)
        } else {
            openCard()
        }
    }
    .opacity(isSelected && charges.count > 1 ? 0 : 1)
    .css("day-cell")
    .align(horizontal: .center, vertical: .center)
    .accessibleLabel("\(day.longLabel), \(names)\(isPaid ? ", paid" : "")")
    .tooltip(charges.count == 1
        ? "\(names). Click to mark as \(isPaid ? "not paid" : "paid"). Right-click to edit."
        : names)
    .onRightClick {
        if charges.count == 1 {
            actions.edit(primary.subscription)
        } else {
            openCard()
        }
    }
    .onHover { [weak zoom] isHovered in zoom?.zoom(to: isHovered ? 1.12 : 1) }
    .draggable(text: ChargeDragPayload.text(for: primary)) { chargeDragPreview(primary) }
    return dropping(button, on: day, actions: actions)
}

@MainActor
private func emptyDayCell(
    _ day: CalendarDay, isToday: Bool, isSelected: Bool, isInMonth: Bool, actions: OverviewActions
) -> Widget {
    var classes = ["day-cell"]
    if isToday { classes.append("today") }
    if isSelected { classes.append("selected") }
    if !isInMonth { classes.append("outside") }
    let button = Button(child: Label(String(day.day)).css("text-13-medium")) { actions.add(day) }
        .cssClasses(classes)
        .align(horizontal: .center, vertical: .center)
        .accessibleLabel(day.longLabel)
        .tooltip("Add a subscription on \(day.longLabel)")
    return dropping(button, on: day, actions: actions)
}

@MainActor
private func dropping(_ button: Button, on day: CalendarDay, actions: OverviewActions) -> Button {
    button.dropTarget(
        accept: { text in _ = actions.drop(text, on: day) },
        onHover: { [weak button] isOver in button?.cssClass("drop-target", isOver) })
    return button
}

@MainActor
private func chargeIconStack(_ charges: [Charge], tilt: Double, context: AppContext) -> (Widget, RotatedScaled) {
    let primary = shadowedTile(charges[0].subscription, size: 27, context: context, angle: -tilt)
    guard charges.count > 1 else { return (primary, primary) }
    let second = shadowedTile(charges[1].subscription, size: 27, context: context, angle: tilt * 1.6)
        .margin(top: 0, leading: 4, bottom: 0, trailing: 0)
    let stack = Overlay(child: second, overlays: [primary.align(horizontal: .start, vertical: .start)])
    return (stack, primary)
}
