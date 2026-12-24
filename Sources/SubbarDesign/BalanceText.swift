import SubbarCore
import SwiftUI

package struct MonthBalanceText: View {
    private let balance: MonthBalance
    private let format: MoneyFormat
    private let currency: String
    private let size: CGFloat
    private let alignment: HorizontalAlignment

    @Environment(\.palette) private var palette

    package init(
        _ balance: MonthBalance, format: MoneyFormat, currency: String, size: CGFloat,
        alignment: HorizontalAlignment = .center
    ) {
        self.balance = balance
        self.format = format
        self.currency = currency
        self.size = size
        self.alignment = alignment
    }

    package var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            if balance.isFullyPaid {
                Text("All paid! 😊")
                    .themedTitle(size: size * 0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(height: size * 1.25)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            } else {
                Text(money(balance.remaining.amount))
                    .themedTitle(size: size)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(height: size * 1.25)
                    .contentTransition(
                        .numericText(value: NSDecimalNumber(decimal: balance.remaining.amount).doubleValue))
                    .transition(.opacity)
            }
            Text(caption)
                .themedText(size: max(11, size * 0.31))
                .lineLimit(2)
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(palette.secondaryText)
        }
        .animation(.spring(duration: 0.4, bounce: 0.35), value: balance)
        .accessibilityElement(children: .combine)
    }

    private var caption: String {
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

    private func money(_ amount: Decimal) -> String {
        format.string(amount, in: currency)
    }
}
