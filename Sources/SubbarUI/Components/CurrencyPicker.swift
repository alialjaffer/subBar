import SubbarCore
import SubbarDesign
import SwiftUI

struct CurrencyPicker<Selection: Hashable, Leading: View>: View {
    @Binding var selection: Selection
    let tag: (String) -> Selection
    @ViewBuilder var leading: Leading

    @Environment(CurrencyModel.self) private var currency

    var body: some View {
        Picker("Currency", selection: $selection) {
            leading
            ForEach(codes, id: \.self) { code in
                Text(label(for: code)).tag(tag(code))
            }
        }
        .labelsHidden()
    }

    private var codes: [String] {
        let common = [currency.main, "USD", "EUR", "GBP"]
        let first = common.enumerated().filter { common.firstIndex(of: $0.element) == $0.offset }.map(\.element)
        return first + Locale.commonISOCurrencyCodes.filter { !first.contains($0) }
    }

    private func label(for code: String) -> String {
        currency.format.menuLabel(for: code)
    }
}

extension MoneyFormat {
    func menuLabel(for code: String) -> String {
        let symbol = symbol(for: code)
        return symbol == code || symbol.isEmpty ? code : "\(code)  \(symbol)"
    }
}
