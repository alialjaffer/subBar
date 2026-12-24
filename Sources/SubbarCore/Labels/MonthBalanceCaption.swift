import Foundation

public enum MonthBalanceCaption {
    public static let allPaidTitle = "All paid! 😊"

    public static func title(_ balance: MonthBalance, format: MoneyFormat, currency: String) -> String {
        balance.isFullyPaid ? allPaidTitle : format.string(balance.remaining.amount, in: currency)
    }

    public static func caption(_ balance: MonthBalance, format: MoneyFormat, currency: String) -> String {
        let month = balance.month.name
        let total = format.string(balance.total.amount, in: currency)
        let text = if balance.isFullyPaid {
            "\(total) paid in \(month)"
        } else if balance.isPartlyPaid {
            "Left of \(total) in \(month)"
        } else {
            "Due in \(month)"
        }
        guard balance.total.unconvertedCount > 0 else { return text }
        return "\(text), without \(balance.total.unconvertedCount) in other currencies"
    }
}
