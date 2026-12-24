import Foundation
import SubbarCore

enum MonthBalanceCaption {
    static func amount(_ balance: MonthBalance, money: (Decimal) -> String) -> String {
        balance.isFullyPaid ? "All paid! 😊" : money(balance.remaining.amount)
    }

    static func text(_ balance: MonthBalance, money: (Decimal) -> String) -> String {
        let month = balance.month.name
        let text = if balance.isFullyPaid {
            "\(money(balance.total.amount)) paid in \(month)"
        } else if balance.isPartlyPaid {
            "Left of \(money(balance.total.amount)) in \(month)"
        } else {
            "Due in \(month)"
        }
        guard balance.total.unconvertedCount > 0 else { return text }
        return "\(text), without \(balance.total.unconvertedCount) in other currencies"
    }
}
