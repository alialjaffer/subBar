import GtkKit
import SubbarLinuxStyle

@MainActor
final class CurrencyField: Box {
    init(context: AppContext, state: SettingsState) {
        let currency = context.currency
        let label = Label("").css("text-13-medium").ellipsize(.end).xalign(0).hexpand()
        let chevron = RotatedScaled(Icon(IconName.chevronDown.resourceName, pixelSize: 9)).align(vertical: .center)
        let trigger = Button(
            child: Box(.horizontal, spacing: 6, children: [label, chevron]),
            onClick: { state.toggleCurrencies() }
        )
        .css("dropdown-button")
        .sizeRequest(height: 34)
        .accessibleLabel("Main currency")
        let search = Entry(placeholder: "Riyal, euro, USD…", get: { state.query }, set: { state.query = $0 })
            .themedField()
            .accessibleLabel("Search currencies")
        let drawer = Box(.vertical, children: [
            Box(.vertical, spacing: 6, children: [search, ScrollArea(currencyList(context: context, state: state), maxHeight: 158).sizeRequest(height: 158),
            ])
                .margin(10),
        ])
        .css("card")

        label.bind { [weak label] _ in
            let text = currency.format.menuLabel(for: currency.main)
            label?.setText(currency.chosen == nil ? "Automatic, \(text)" : text)
        }
        chevron.bind { [weak chevron] _ in
            chevron?.setTransform(angleDegrees: state.showsCurrencies ? 180 : 0, scale: 1)
        }
        trigger.bind { [weak trigger] _ in
            setCSSClass("open", on: state.showsCurrencies, of: trigger)
        }
        drawer.bind { widget in
            _ = widget.visible(state.showsCurrencies)
        }
        super.init(.vertical, spacing: 8, children: [trigger, drawer])
    }
}
