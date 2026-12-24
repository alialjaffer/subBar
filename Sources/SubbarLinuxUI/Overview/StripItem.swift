import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func stripItem(_ charge: Charge, context: AppContext, actions: OverviewActions) -> Widget {
    let model = actions.model
    let isToday = charge.day == model.today
    let isPaid = charge.isPaid(today: model.today)
    let icon = subscriptionIcon(charge.subscription, size: 38, context: context)
    if actions.pulse.take(charge) {
        icon.pulse(paid: isPaid)
    }
    var dayParts: [Widget] = []
    if isPaid {
        dayParts.append(checkMark(size: 8, color: context.palette?.good.rgba() ?? RGBA(hex: 0x30A46C)))
    }
    dayParts.append(Label(String(charge.day.day)).css("text-13-semibold"))
    let item = Box(.vertical, spacing: 7, children: [
        Label(isToday ? "Today" : charge.day.weekdayLabel).css(classes: isToday ? ["text-10-5-medium"] : ["text-10-5-medium", "muted"]),
        icon,
        Box(.horizontal, spacing: 3, children: dayParts).align(horizontal: .center),
    ])
    .align(horizontal: .center, vertical: .center)
    .sizeRequest(width: 58)
    let name = charge.subscription.name
    let date = charge.day.longLabel
    return Button(child: item) { actions.togglePaid(charge) }
        .css("list-row")
        .accessibleLabel("\(name), \(date)")
        .tooltip("\(name). Click to mark as paid or not paid. Right-click to edit.")
        .onRightClick { actions.edit(charge.subscription) }
}
