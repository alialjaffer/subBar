import Foundation

public enum MonthBalanceCaption {
    public static let allPaidTitle = "All paid! 😊"

    public static func title(_ balance: MonthBalance, format: MoneyFormat, currency: String) -> String {
        balance.isFullyPaid ? allPaidTitle : format.string(balance.remaining.amount, in: currency)
    }

    public static func caption(
        _ balance: MonthBalance, format: MoneyFormat, currency: String, now: Date = .now,
        timeZone: TimeZone = .current
    ) -> String {
        let month = balance.month.name
        let total = format.string(balance.total.amount, in: currency)
        var text = if balance.isFullyPaid {
            "\(total) paid in \(month)"
        } else if balance.isPartlyPaid {
            "Left of \(total) in \(month)"
        } else {
            "Due in \(month)"
        }
        if balance.total.unconvertedCount > 0 {
            text += ", without \(balance.total.unconvertedCount) in other currencies"
        }
        if let date = balance.rates?.staleLabel(at: now, timeZone: timeZone) {
            text += ", rates from \(date)"
        }
        return text
    }
}
