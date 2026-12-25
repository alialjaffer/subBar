import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct DayCardAnchors {
    var day: Anchor<CGRect>?
    var calendar: Anchor<CGRect>?
}

struct DayCardAnchorKey: SwiftUI.PreferenceKey {
    static var defaultValue: DayCardAnchors { DayCardAnchors() }

    static func reduce(value: inout DayCardAnchors, nextValue: () -> DayCardAnchors) {
        let next = nextValue()
        value.day = value.day ?? next.day
        value.calendar = value.calendar ?? next.calendar
    }
}

struct DayCard: View {
    let day: CalendarDay
    let charges: [Charge]
    let today: CalendarDay
    let layout: DayCardLayout
    let onEdit: (Subscription) -> Void
    let onTogglePaid: (Charge) -> Void
    let onClose: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .contentShape(.rect)
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            CardOutline(layout: layout, corner: palette.corner(16))
                .fill(palette.card)
                .overlay { CardOutline(layout: layout, corner: palette.corner(16)).stroke(palette.border, lineWidth: 1) }
                .compositingGroup()
                .shadow(color: palette.shadow.opacity(palette.isLight ? 0.2 : 0.5), radius: 16, y: 6)
                .onTapGesture {}
            Button(action: onClose) {
                Text(String(day.day))
                    .themedText(size: 13, weight: .semibold)
                    .foregroundStyle(palette.accentText)
                    .frame(width: 28, height: 28)
                    .background(palette.accent, in: palette.shape(14))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Close \(day.longLabel)")
            .position(layout.day)
            VStack(spacing: 8) {
                header
                rows
            }
            .frame(width: layout.frame.width, height: layout.frame.height, alignment: .top)
            .offset(x: layout.frame.minX, y: layout.frame.minY)
        }
        .onExitCommand(perform: onClose)
    }

    private var header: some View {
        HStack {
            Text(day.longLabel).themedTitle(size: 15)
            Spacer()
            Text(currency.format.string(total.amount, in: currency.main)).themedFigure(size: 14)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(height: DayCardLayout.headerHeight)
        .overlay(alignment: .bottom) { palette.border.frame(height: 1) }
        .padding(.horizontal, 14)
    }

    private var rows: some View {
        ScrollView {
            VStack(spacing: 0) { ForEach(charges, content: row) }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: layout.rowsHeight)
        .mask {
            VStack(spacing: 0) {
                Color.black
                if layout.scrolls(count: charges.count) {
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 18)
                }
            }
        }
    }

    private var total: ChargeTotal { charges.total(using: currency.converter) }

    private func row(_ charge: Charge) -> some View {
        let isPaid = charge.isPaid(today: today)
        return DayCardRow(charge: charge, isPaid: isPaid)
            .chargeClicks(
                label: "\(charge.subscription.name), \(isPaid ? "paid" : "not paid")",
                onClick: {
                    onTogglePaid(charge)
                    Haptics.tick()
                },
                onEdit: { onEdit(charge.subscription) })
            .help("\(charge.subscription.name). Click to mark as \(isPaid ? "not paid" : "paid"). Right-click to edit.")
    }
}

private struct DayCardRow: View {
    let charge: Charge
    let isPaid: Bool

    @State private var isHovered = false
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        let subscription = charge.subscription
        let converted = currency.converter.price(of: subscription)
        HStack(spacing: 10) {
            SubscriptionIcon(subscription, size: 28).paidAnimation(isPaid: isPaid)
            Text(subscription.name).themedText(size: 13, weight: .semibold).lineLimit(1)
            Spacer()
            Text(
                converted.map { currency.format.string($0, in: currency.main) }
                    ?? currency.format.string(subscription.price, in: subscription.currency))
                .themedFigure(size: 13)
                .fixedSize()
            Image(systemName: isPaid ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 14))
                .foregroundStyle(isPaid ? palette.good : palette.mutedText)
                .contentTransition(.symbolEffect(.replace))
        }
        .padding(.horizontal, 8)
        .frame(height: DayCardLayout.rowHeight)
        .background(palette.control.opacity(isHovered ? 1 : 0), in: palette.shape(10))
        .animation(Motion.fade, value: isHovered)
        .padding(.horizontal, 6)
        .onHover { isHovered = $0 }
    }
}

private struct CardOutline: Shape {
    let layout: DayCardLayout
    let corner: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for step in layout.outline(corner: corner) {
            switch step {
            case .move(let point): path.move(to: point)
            case .line(let point): path.addLine(to: point)
            case .curve(let first, let second, let end): path.addCurve(to: end, control1: first, control2: second)
            }
        }
        path.closeSubpath()
        return path
    }
}
