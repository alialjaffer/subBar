import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct SubscriptionRow: View {
    let subscription: Subscription
    let detail: String
    var yearAhead: Decimal?
    var isPaid: Bool?

    @Environment(CurrencyModel.self) private var currency
    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 10) {
            SubscriptionIcon(subscription, size: 30).paidAnimation(isPaid: isPaid ?? false)
            VStack(alignment: .leading, spacing: 1) {
                Text(subscription.name)
                    .themedText(size: 13, weight: .semibold)
                    .lineLimit(1)
                Text(detail)
                    .themedText(size: 11)
                    .foregroundStyle(palette.secondaryText)
            }
            Spacer()
            prices
            if let isPaid {
                Image(systemName: isPaid ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 14))
                    .foregroundStyle(isPaid ? palette.good : palette.mutedText)
                    .contentTransition(.symbolEffect(.replace))
            } else if isHovered {
                Image(systemName: "pencil").font(.system(size: 11)).foregroundStyle(palette.secondaryText)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 42)
        .background(palette.control.opacity(isHovered ? 1 : 0), in: palette.shape(10))
        .animation(Motion.fade, value: isHovered)
        .contentShape(.rect)
        .onHover { isHovered = $0 }
    }

    private var prices: some View {
        let original = currency.format.string(subscription.price, in: subscription.currency)
        let converted = currency.converter.price(of: subscription)
        return VStack(alignment: .trailing, spacing: 1) {
            Text(converted.map { currency.format.string($0, in: currency.main) } ?? original)
                .themedFigure(size: 13)
            if let caption = caption(original: original, converted: converted) {
                Text(caption).themedFigure(size: 10.5, weight: .regular).foregroundStyle(palette.secondaryText)
            }
        }
    }

    private func caption(original: String, converted: Decimal?) -> String? {
        if let yearAhead {
            let amount = currency.format.string(yearAhead, in: currency.main)
            return subscription.endDate == nil ? "\(amount) a year" : "\(amount) left"
        }
        return converted != nil && subscription.currency != currency.main ? original : nil
    }
}
