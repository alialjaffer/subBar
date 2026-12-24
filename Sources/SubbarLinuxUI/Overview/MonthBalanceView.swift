import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func monthBalanceView(context: AppContext, model: OverviewModel) -> Widget {
    let amount = Label("").css("title-42").ellipsize(.end)
    let caption = Label("").css("text-13", "secondary").wrap().xalign(0.5)
    return Box(.vertical, spacing: 2, children: [amount, caption])
        .align(horizontal: .center)
        .margin(top: 16, leading: 22, bottom: 0, trailing: 22)
        .bind { [weak amount, weak caption] _ in
            guard let amount, let caption else { return }
            let charges = context.store.subscriptions.charges(in: model.month)
            let balance = MonthBalance(charges, in: model.month, today: model.today, using: context.currency.converter)
            let format = context.currency.format
            let currency = context.currency.main
            amount.setText(MonthBalanceCaption.title(balance, format: format, currency: currency))
            caption.setText(MonthBalanceCaption.caption(balance, format: format, currency: currency))
            amount.cssClass("title-34", balance.isFullyPaid)
            amount.cssClass("title-42", !balance.isFullyPaid)
        }
}
