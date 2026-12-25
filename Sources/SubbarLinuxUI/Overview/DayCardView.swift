import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

struct DayCardPlace {
    let day: CalendarDay
    let charges: [Charge]
    let layout: DayCardLayout
}

@MainActor
func dayCardSlot(context: AppContext, actions: OverviewActions) -> Widget {
    Live { [context, actions] in
        guard let place = actions.openCard else { return Box() }
        return dayCard(place, context: context, actions: actions)
    }
    .expand()
    .bind { [actions] widget in widget.visible(actions.openCard != nil) }
}

@MainActor
private func dayCard(_ place: DayCardPlace, context: AppContext, actions: OverviewActions) -> Widget {
    let layout = place.layout
    let palette = context.palette
    let background = Canvas { cr, _, _ in drawDayCard(cr, layout: layout, palette: palette) }
        .expand()
        .align(horizontal: .fill, vertical: .fill)
        .onClick { actions.model.clearSelection() }
    let number = Label(String(place.day.day)).css("text-13-semibold", "on-accent")
        .align(horizontal: .center, vertical: .center)
    let circle = Button(child: number) { actions.model.clearSelection() }
        .css("button-plain")
        .accessibleLabel("Close \(place.day.longLabel)")
        .sizeRequest(width: 28, height: 28)
        .align(horizontal: .start, vertical: .start)
        .margin(top: Int(layout.day.y) - 14, leading: Int(layout.day.x) - 14)
    let rows = place.charges.map { dayCardRow($0, context: context, actions: actions) }
    let list = ScrollArea(Box(.vertical, spacing: 0, children: rows))
        .sizeRequest(height: Int(layout.rowsHeight))
        .margin(top: 0, leading: 6, bottom: 0, trailing: 6)
    let content = Box(.vertical, spacing: 8, children: [dayCardHeader(place, context: context), list])
        .sizeRequest(width: Int(layout.frame.width), height: Int(layout.frame.height))
        .align(horizontal: .start, vertical: .start)
        .margin(top: Int(layout.frame.minY), leading: Int(layout.frame.minX))
    return Overlay(child: background, overlays: [circle, content]).expand()
}

@MainActor
private func dayCardHeader(_ place: DayCardPlace, context: AppContext) -> Widget {
    let total = place.charges.total(using: context.currency.converter)
    let titles = Box(.horizontal, spacing: 8, children: [
        Label(place.day.longLabel).css("title-15").ellipsize(.end).xalign(0).hexpand(),
        Label(MoneyText.string(total.amount, in: context.currency)).css("figure-14").xalign(1),
    ])
    .sizeRequest(height: Int(DayCardLayout.headerHeight) - 1)
    return Box(.vertical, children: [titles, Box().css("divider").sizeRequest(height: 1)])
        .margin(top: 0, leading: 14, bottom: 0, trailing: 14)
}

@MainActor
private func dayCardRow(_ charge: Charge, context: AppContext, actions: OverviewActions) -> Widget {
    Live { [context, actions] in
        let subscription = context.store.subscriptions.first { $0.id == charge.subscription.id } ?? charge.subscription
        let today = actions.model.today
        let isPaid = subscription.isPaid(on: charge.day, today: today)
        let current = [subscription].charges(in: charge.day.calendarMonth).first { $0.day == charge.day } ?? charge
        let currency = context.currency
        let amount = currency.converter.price(of: subscription).map { MoneyText.string($0, in: currency) }
            ?? currency.format.string(subscription.price, in: subscription.currency)
        let icon = subscriptionIcon(subscription, size: 28, context: context)
        if actions.pulse.take(current) { icon.pulse(paid: isPaid) }
        let row = Box(.horizontal, spacing: 10, children: [
            icon.align(vertical: .center),
            Label(subscription.name).css("text-13-semibold").ellipsize(.end).xalign(0).hexpand(),
            Label(amount).css("figure-13").xalign(1),
            Icon((isPaid ? IconName.checkmarkCircleFill : IconName.circle).resourceName, pixelSize: 14)
                .css(isPaid ? "good-text" : "muted"),
        ])
        .css("list-row")
        .sizeRequest(height: Int(DayCardLayout.rowHeight))
        return Button(child: row) { actions.togglePaid(current) }
            .css("button-plain")
            .accessibleLabel("\(subscription.name), \(isPaid ? "paid" : "not paid")")
            .tooltip("\(subscription.name). Click to mark as \(isPaid ? "not paid" : "paid"). Right-click to edit.")
            .onRightClick { actions.edit(subscription) }
    }
}

@MainActor
private func drawDayCard(_ cr: Cairo, layout: DayCardLayout, palette: LinuxPalette?) {
    let steps = layout.outline(corner: palette?.corner(16) ?? 16)
    func trace() {
        cr.newPath()
        for step in steps {
            switch step {
            case .move(let point): cr.move(toX: point.x, y: point.y)
            case .line(let point): cr.line(toX: point.x, y: point.y)
            case .curve(let first, let second, let end):
                cr.curve(
                    toX: end.x, y: end.y, controlX1: first.x, controlY1: first.y, controlX2: second.x,
                    controlY2: second.y)
            }
        }
        cr.closePath()
    }
    cr.save()
    cr.translate(x: 0, y: 5)
    for width in stride(from: 26.0, through: 2, by: -4) {
        trace()
        cr.stroke(color: RGBA(hex: 0x000000, alpha: 0.028), width: width)
    }
    cr.restore()
    trace()
    cr.fill(color: palette?.card.rgba() ?? RGBA(hex: 0x2C2C2E))
    trace()
    cr.stroke(color: palette?.border.rgba() ?? RGBA(hex: 0x48484A), width: 1)
    cr.roundedRectangle(
        x: layout.day.x - 14, y: layout.day.y - 14, width: 28, height: 28, radius: min(palette?.corner(14) ?? 14, 14))
    cr.fill(color: palette?.accent.rgba() ?? RGBA(hex: 0x0A84FF))
}
