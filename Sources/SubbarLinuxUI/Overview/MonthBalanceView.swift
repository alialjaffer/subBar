import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

enum MonthBalanceSize {
    static let width = PanelMetrics.width - 2 * 22
    static let classes = ["title-42", "title-34", "title-30", "title-26", "title-22"]

    static func choices(isFullyPaid: Bool) -> ArraySlice<String> {
        classes.dropFirst(isFullyPaid ? 1 : 0)
    }
}

@MainActor
func monthBalanceView(context: AppContext, model: OverviewModel) -> Widget {
    let amount = Label("").ellipsize(.end)
    let caption = Label("").css("text-13", "secondary").wrap().xalign(0.5)
    var isFullyPaid = false
    let fit: @MainActor () -> Void = { [weak amount] in
        guard let amount else { return }
        fitTitle(amount, choices: MonthBalanceSize.choices(isFullyPaid: isFullyPaid), width: MonthBalanceSize.width)
    }
    return Box(.vertical, spacing: 2, children: [amount, caption])
        .align(horizontal: .center)
        .margin(top: 16, leading: 22, bottom: 0, trailing: 22)
        .bind { [weak amount, weak caption] _ in
            guard let amount, let caption else { return }
            _ = context.palette
            let charges = context.store.subscriptions.charges(in: model.month)
            let balance = MonthBalance(charges, in: model.month, today: model.today, using: context.currency.converter)
            let format = context.currency.format
            let currency = context.currency.main
            amount.setText(MonthBalanceCaption.title(balance, format: format, currency: currency))
            caption.setText(MonthBalanceCaption.caption(balance, format: format, currency: currency))
            isFullyPaid = balance.isFullyPaid
            fit()
        }
        .onAppear(fit)
}

@MainActor
func fitTitle(_ label: Label, choices: ArraySlice<String>, width: Int) {
    for choice in choices {
        for other in MonthBalanceSize.classes { label.cssClass(other, other == choice) }
        if label.naturalWidth <= width { return }
    }
}
