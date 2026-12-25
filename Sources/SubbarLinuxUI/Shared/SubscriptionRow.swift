import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
public func subscriptionRow(
    _ subscription: Subscription, detail: String, context: AppContext, isPaid: Bool? = nil,
    yearAhead: Decimal? = nil, onOpen: @escaping @MainActor () -> Void
) -> Widget {
    Live { [context] in
        let currency = context.currency
        let original = currency.format.string(subscription.price, in: subscription.currency)
        let converted = currency.converter.price(of: subscription)
        let amount = converted.map { currency.format.string($0, in: currency.main) } ?? original
        let caption = priceCaption(
            subscription, original: original, converted: converted, yearAhead: yearAhead, context: context)
        let prices = Box(.vertical, spacing: 1, children: [
            Label(amount).css("figure-13").xalign(1),
            caption.map { Label($0).css("figure-10-5-regular", "secondary").xalign(1) },
        ].compactMap { $0 }).align(horizontal: .end, vertical: .center)
        let names = Box(.vertical, spacing: 1, children: [
            Label(subscription.name).css("text-13-semibold").ellipsize(.end).xalign(0),
            Label(detail).css("text-11", "secondary").ellipsize(.end).xalign(0),
        ]).align(vertical: .center).hexpand()
        let pencil = Icon(IconName.pencil.resourceName, pixelSize: 11).css("secondary").visible(false)
        let row = Box(.horizontal, spacing: 10, children: [
            subscriptionIcon(subscription, size: 30, context: context),
            names,
            prices,
            statusMark(isPaid: isPaid, pencil: pencil),
        ])
        .css("list-row")
        .sizeRequest(height: 42)
        .margin(top: 0, leading: 8, bottom: 0, trailing: 8)
        .onHover { isInside in _ = pencil.visible(isInside && isPaid == nil) }
        return row.onClick(onOpen)
    }
}

@MainActor
private func statusMark(isPaid: Bool?, pencil: Icon) -> Widget {
    guard let isPaid else { return pencil }
    return Icon(
        (isPaid ? IconName.checkmarkCircleFill : IconName.circle).resourceName, pixelSize: 14
    ).css(isPaid ? "good-text" : "muted").align(vertical: .center)
}

@MainActor
private func priceCaption(
    _ subscription: Subscription, original: String, converted: Decimal?, yearAhead: Decimal?, context: AppContext
) -> String? {
    let currency = context.currency
    if let yearAhead {
        let amount = currency.format.string(yearAhead, in: currency.main)
        return subscription.endDate == nil ? "\(amount) a year" : "\(amount) left"
    }
    return converted != nil && subscription.currency != currency.main ? original : nil
}
