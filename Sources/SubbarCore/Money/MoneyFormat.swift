import Foundation

public struct MoneyFormat: Sendable {
    private static let latinSymbols = [
        "SAR": "SR", "AED": "Dh", "QAR": "QR", "KWD": "KD", "BHD": "BD", "OMR": "RO", "JOD": "JD",
    ]

    private let main: String
    private let locale: Locale

    public init(main: String, locale: Locale = .current) {
        self.main = main
        self.locale = locale
    }

    public func string(_ amount: Decimal, in currency: String) -> String {
        if currency != main, symbol(for: currency) == symbol(for: main) {
            return amount.formatted(.currency(code: currency).presentation(.isoCode).locale(locale))
        }
        return narrow(amount, currency)
    }

    public func short(_ amount: Decimal, in currency: String) -> String {
        let units: [(Decimal, String)] = [(1_000_000_000, "B"), (1_000_000, "M"), (1_000, "K")]
        guard abs(amount) >= 100_000, let (size, letter) = units.first(where: { abs(amount) >= $0.0 }) else {
            return string(amount, in: currency)
        }
        let text = (amount / size).formatted(.number.precision(.fractionLength(0...1)).rounded(rule: .down).locale(locale))
        return symbol(for: currency) + text + letter
    }

    public func symbol(for currency: String) -> String {
        narrow(0, currency).trimmingCharacters(
            in: .decimalDigits.union(.whitespaces).union(.controlCharacters).union(CharacterSet(charactersIn: ".,٫٬")))
    }

    private func narrow(_ amount: Decimal, _ currency: String) -> String {
        let text = amount.formatted(.currency(code: currency).presentation(.narrow).locale(locale))
        guard let symbol = Self.latinSymbols[currency] else { return text }
        return text.replacingOccurrences(of: currency, with: symbol)
    }
}
