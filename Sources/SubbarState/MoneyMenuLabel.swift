import SubbarCore

extension MoneyFormat {
    package func menuLabel(for code: String) -> String {
        let symbol = symbol(for: code)
        return symbol == code || symbol.isEmpty ? code : "\(symbol) \(code)"
    }
}
