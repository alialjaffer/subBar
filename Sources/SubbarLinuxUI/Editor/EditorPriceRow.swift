import Foundation
import GtkKit
import SubbarCore
import SubbarState

@MainActor
func editorPriceRow(model: EditorModel, submit: @escaping @MainActor () -> Void) -> Widget {
    let price = Entry(placeholder: "9.99")
        .themedField()
        .sizeRequest(height: 34)
        .accessibleLabel("Price")
    price.onChange { text in model.edit { $0.price = editorDecimal(text) } }
    price.onSubmit { _ in submit() }
    price.bind { [weak price] _ in
        guard let price else { return }
        let wanted = model.read { $0.price }
        guard editorDecimal(price.text) != wanted else { return }
        price.text = wanted.map { "\($0)" } ?? ""
    }
    let currency = editorDrawerButton(
        label: "Currency",
        text: { editorCurrencyLabel(model.read { $0.currency }, format: model.context.currency.format) },
        isOpen: { model.shape.openDrawer == .currency },
        action: { model.toggle(.currency) })
    let row = Box(.horizontal, spacing: 8, children: [
        stackedField("Price", price).hexpand(),
        stackedField("Currency", currency).sizeRequest(width: 118),
    ])
    let drawer = Live { () -> Widget in
        model.shape.openDrawer == .currency
            ? editorCurrencyDrawer(model: model, selection: model.draft.currency)
            : Box(.vertical)
    }
    return Box(.vertical, spacing: 8, children: [row, drawer])
}

func editorDecimal(_ text: String) -> Decimal? {
    Decimal(string: text.replacingOccurrences(of: ",", with: "."))
}

func editorCurrencyLabel(_ code: String, format: MoneyFormat) -> String {
    let symbol = format.symbol(for: code)
    return symbol == code || symbol.isEmpty ? code : "\(symbol) \(code)"
}
