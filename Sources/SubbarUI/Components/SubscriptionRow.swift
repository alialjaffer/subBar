import SubbarCore
import SubbarDesign
import SwiftUI

struct SubscriptionRow: View {
    let subscription: Subscription
    let detail: String

    @Environment(CurrencyModel.self) private var currency
    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 10) {
            SubscriptionIcon(subscription, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(subscription.name)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.secondaryText)
            }
            Spacer()
            prices
            if isHovered {
                Image(systemName: "pencil").font(.system(size: 11)).foregroundStyle(palette.secondaryText)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 42)
        .background(isHovered ? palette.control : .clear, in: .rect(cornerRadius: 10))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .help("Edit \(subscription.name)")
    }

    private var prices: some View {
        let original = currency.format.string(subscription.price, in: subscription.currency)
        let converted = currency.converter.price(of: subscription)
        return VStack(alignment: .trailing, spacing: 1) {
            Text(converted.map { currency.format.string($0, in: currency.main) } ?? original)
                .font(.system(size: 13, weight: .semibold))
            if converted != nil, subscription.currency != currency.main {
                Text(original).font(.system(size: 11)).foregroundStyle(palette.secondaryText)
            }
        }
        .monospacedDigit()
    }
}
