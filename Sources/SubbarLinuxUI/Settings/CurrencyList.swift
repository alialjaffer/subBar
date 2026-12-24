import GtkKit
import SubbarState

@MainActor
func currencyList(context: AppContext, state: SettingsState) -> Widget {
    Live {
        guard state.showsCurrencies else { return Box(.vertical).visible(false) }
        return currencyRows(context: context, state: state)
    }
}

@MainActor
private func currencyRows(context: AppContext, state: SettingsState) -> Widget {
    let currency = context.currency
    let format = currency.format
    var rows: [Widget] = []
    if state.query.isEmpty {
        rows.append(
            currencyRow(
                symbol: format.symbol(for: currency.detected), name: "Automatic", code: currency.detected,
                isSelected: currency.chosen == nil
            ) {
                currency.chosen = nil
                state.closeCurrencies()
            })
    }
    for code in CurrencyOptions.codes(main: currency.main, query: state.query) {
        rows.append(
            currencyRow(
                symbol: format.symbol(for: code), name: CurrencyOptions.name(of: code), code: code,
                isSelected: currency.chosen == code
            ) {
                currency.chosen = code
                state.closeCurrencies()
            })
    }
    return Box(.vertical, children: rows)
}
