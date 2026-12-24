import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct ChargeList: View {
    @Bindable var model: OverviewModel
    let charges: [Charge]
    let onEdit: (Subscription) -> Void
    let onTogglePaid: (Charge) -> Void

    static func compactHeight(for count: Int) -> CGFloat {
        40 + CGFloat(min(count, 4)) * 42
    }

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(title).themedTitle(size: 16)
                Spacer()
                if model.selectedDay == nil {
                    orderMenu
                } else {
                    Button("Show all") { model.clearSelection() }
                        .buttonStyle(PillButtonStyle())
                }
            }
            .frame(height: 26)
            .padding(.horizontal, Metrics.margin)

            if charges.isEmpty {
                Text(emptyMessage)
                    .themedText(size: 12)
                    .foregroundStyle(palette.secondaryText)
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
                    let isPaid = charge.isPaid(today: model.today)
                    SubscriptionRow(
                        subscription: charge.subscription,
                        detail: isPaid ? "Paid" : charge.day.relativeLabel(to: model.today), isPaid: isPaid)
                        .chargeControl(
                            charge,
                            label: "\(charge.subscription.name), \(charge.day.longLabel), \(isPaid ? "paid" : "not paid")",
                            onClick: { onTogglePaid(charge) }, onEdit: { onEdit(charge.subscription) })
                        .help("Click to mark as \(isPaid ? "not paid" : "paid"). Right-click to edit.")
                        .scrollTransition(.interactive) { content, phase in
                            content
                                .blur(radius: phase.isIdentity ? 0 : 5)
                                .opacity(phase.isIdentity ? 1 : 0.35)
                        }
                }
            }
            .padding(.horizontal, Metrics.margin - 8)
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
