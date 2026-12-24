import SubbarCore
import SwiftUI

struct ChargeList: View {
    @Bindable var model: OverviewModel
    let charges: [Charge]
    let onEdit: (Subscription) -> Void

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(title).font(.system(size: 16, weight: .semibold))
                Spacer()
                if model.selectedDay == nil {
                    orderMenu
                } else {
                    Button("Show all") { model.clearSelection() }
                        .buttonStyle(PillButtonStyle())
                }
            }
            .frame(height: 26)
            .padding(.horizontal, Theme.margin)

            if charges.isEmpty {
                Text(emptyMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                rows
            }
        }
    }

    private var title: String {
        if let day = model.selectedDay { return day.longLabel }
        return model.month < model.today.calendarMonth ? "Past" : "Upcoming"
    }

    private var emptyMessage: String {
        model.month == model.today.calendarMonth
            ? "Nothing left to pay this month" : "No charges in \(model.month.name)"
    }

    private var rows: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(charges) { charge in
                    ChargeRow(charge: charge) { onEdit(charge.subscription) }
                        .scrollTransition(.interactive) { content, phase in
                            content
                                .blur(radius: phase.isIdentity ? 0 : 5)
                                .opacity(phase.isIdentity ? 1 : 0.35)
                        }
                }
            }
            .padding(.horizontal, Theme.margin - 8)
            .padding(.bottom, 10)
        }
        .scrollIndicators(.never)
    }

    private var orderMenu: some View {
        Menu {
            Picker("Sort", selection: $model.order) {
                ForEach(ChargeOrder.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 4) {
                Text(model.order.label)
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
            }
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(PillButtonStyle())
        .fixedSize()
        .accessibilityLabel("Sort, \(model.order.label)")
    }
}

private struct ChargeRow: View {
    let charge: Charge
    let onEdit: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @State private var isHovered = false

    var body: some View {
        Button(action: onEdit) {
            HStack(spacing: 10) {
                SubscriptionIcon(charge.subscription, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(charge.subscription.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    Text(charge.day.longLabel)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                prices
            }
            .padding(.horizontal, 8)
            .frame(height: 42)
            .background(isHovered ? Theme.control : .clear, in: .rect(cornerRadius: 10))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help("Edit \(charge.subscription.name)")
    }

    private var prices: some View {
        let subscription = charge.subscription
        let original = currency.format.string(subscription.price, in: subscription.currency)
        let converted = currency.converter.price(of: subscription)
        return VStack(alignment: .trailing, spacing: 1) {
            Text(converted.map { currency.format.string($0, in: currency.main) } ?? original)
                .font(.system(size: 13, weight: .semibold))
            if converted != nil, subscription.currency != currency.main {
                Text(original).font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }
        .monospacedDigit()
    }
}
