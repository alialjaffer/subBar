import Foundation

package enum CurrencyOptions {
    private static let featured = ["USD", "EUR", "GBP"]

    package static func codes(main: String, query: String, locale: Locale = .current) -> [String] {
        guard query.isEmpty else {
            return Locale.commonISOCurrencyCodes.filter {
                $0.localizedCaseInsensitiveContains(query)
                    || name(of: $0, locale: locale).localizedCaseInsensitiveContains(query)
            }
        }
        let first = ([main] + featured).reduce(into: [String]()) { codes, code in
            if !codes.contains(code) { codes.append(code) }
        }
        return first + Locale.commonISOCurrencyCodes.filter { !first.contains($0) }
    }

    package static func name(of code: String, locale: Locale = .current) -> String {
        locale.localizedString(forCurrencyCode: code) ?? code
    }
}
