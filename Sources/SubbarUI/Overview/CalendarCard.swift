import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct CalendarCard: View {
    let model: OverviewModel
    let charges: [Charge]
    let onEdit: (Subscription) -> Void
    let onTogglePaid: (Charge) -> Void
    let onAdd: (CalendarDay) -> Void
    let onDrop: (ChargeDrag, CalendarDay) -> Bool

    @AppStorage(PreferenceKey.firstWeekday) private var firstWeekday = PreferenceDefault.firstWeekday
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 10) {
            monthBar
            if palette.style.calendar == .strip {
                ChargeStrip(model: model, charges: charges, onEdit: onEdit, onTogglePaid: onTogglePaid)
                    .id(model.month)
                    .transition(pageTransition)
            } else {
                weekdayRow
                MonthGrid(
                    model: model, charges: charges, firstWeekday: firstWeekday, onEdit: onEdit,
                    onTogglePaid: onTogglePaid, onAdd: onAdd, onDrop: onDrop)
                    .id(model.month)
                    .transition(pageTransition)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, hasRings ? 20 : 12)
        .padding(.bottom, 12)
        .clipped()
        .opacity(model.selectedDay == nil ? 1 : 0.4)
        .background { CardBackground() }
        .transformAnchorPreference(key: DayCardAnchorKey.self, value: .bounds) { $0.calendar = $1 }
        .overlay(alignment: .top) {
            if hasRings { BindingRings().offset(y: -BindingRings.overhang) }
        }
        .animation(.spring(duration: 0.28, bounce: 0.12), value: model.month)
    }

    private var hasRings: Bool {
        palette.style.calendar == .notebook && palette.style.rings != .none
    }

    private var monthBar: some View {
        HStack(spacing: 5) {
            Button { model.show(model.today.calendarMonth) } label: {
                HStack(spacing: 5) {
                    Text(model.month.name)
                    Text(String(model.month.year)).foregroundStyle(palette.mutedText)
                }
                .themedTitle(size: 16)
            }
            .buttonStyle(.plain)
            .help("Go to the current month")
            Spacer()
            IconButton(label: "Previous month", systemImage: "chevron.left") {
                model.show(model.month.adding(months: -1))
            }
            IconButton(label: "Next month", systemImage: "chevron.right") {
                model.show(model.month.adding(months: 1))
            }
        }
        .padding(.leading, 5)
    }

    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(WeekdayLabels.short(startingOn: firstWeekday), id: \.self) { label in
                Text(label)
                    .themedText(size: 10.5, weight: .medium)
                    .foregroundStyle(palette.mutedText)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var pageTransition: AnyTransition {
        if reduceMotion { return .opacity }
        let incoming: Edge = model.isMovingForward ? .trailing : .leading
        return .push(from: incoming)
    }
}

private struct CardBackground: View {
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            if palette.style.calendar == .notebook {
                page(palette.cardEdge).padding(.horizontal, 7).offset(y: 8)
                page(palette.cardEdge).padding(.horizontal, 3).offset(y: 4)
            }
            page(palette.card)
        }
        .compositingGroup()
        .shadow(color: palette.shadow.opacity(0.1), radius: 12, y: 6)
    }

    private func page(_ fill: Color) -> some View {
        let shape = palette.shape(18)
        return shape.fill(fill).overlay(shape.strokeBorder(palette.border, lineWidth: 1))
    }
}
