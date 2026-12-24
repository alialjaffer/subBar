import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct ChargeStrip: View {
    static let height: CGFloat = 92

    let model: OverviewModel
    let charges: [Charge]
    let onEdit: (Subscription) -> Void
    let onTogglePaid: (Charge) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        Group {
            if charges.isEmpty {
                Text("No charges in \(model.month.name)")
                    .themedText(size: 12)
                    .foregroundStyle(palette.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                strip
            }
        }
        .frame(height: Self.height)
    }

    private var strip: some View {
        ScrollViewReader { scroller in
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(charges) { charge in
                        StripItem(
                            charge: charge, isToday: charge.day == model.today,
                            isPaid: charge.isPaid(today: model.today))
                            .chargeClicks(
                                label: "\(charge.subscription.name), \(charge.day.longLabel)",
                                onClick: {
                                    onTogglePaid(charge)
                                    Haptics.tick()
                                }, onEdit: { onEdit(charge.subscription) })
                            .help("\(charge.subscription.name). Click to mark as paid or not paid. Right-click to edit.")
                    }
                }
                .padding(.horizontal, 14)
                .frame(maxHeight: .infinity)
            }
            .scrollIndicators(.never)
            .fadedEdges(leading: 28, trailing: 28)
            .onAppear {
                guard let next = charges.first(where: { !$0.isPaid(today: model.today) }) else { return }
                scroller.scrollTo(next.id, anchor: .center)
            }
        }
        .padding(.horizontal, -14)
    }
}

private struct StripItem: View {
    let charge: Charge
    let isToday: Bool
    let isPaid: Bool

    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 7) {
            Text(isToday ? "Today" : charge.day.weekdayLabel)
                .themedText(size: 10.5, weight: .medium)
                .foregroundStyle(isToday ? palette.text : palette.mutedText)
            SubscriptionIcon(charge.subscription, size: 38).paidAnimation(isPaid: isPaid)
            HStack(spacing: 3) {
                if isPaid {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(palette.good)
                        .transition(.scale(scale: 0.1).combined(with: .opacity))
                }
                Text(String(charge.day.day)).themedText(size: 13, weight: .semibold)
            }
            .animation(Motion.pop, value: isPaid)
        }
        .lineLimit(1)
        .frame(width: 58)
        .frame(maxHeight: .infinity)
        .background(palette.control.opacity(isHovered ? 1 : 0), in: palette.shape(12))
        .animation(Motion.fade, value: isHovered)
        .onHover { isHovered = $0 }
    }
}
