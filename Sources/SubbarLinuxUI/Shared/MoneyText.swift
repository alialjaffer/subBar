import Foundation
import SubbarCore
import SubbarState

@MainActor
enum MoneyText {
    static func string(_ amount: Decimal, in currency: CurrencyModel) -> String {
        currency.format.string(amount, in: currency.main)
    }
}
