import SubbarCore
import SubbarDesign
import SwiftUI

struct MonthGrid: View {
    let month: CalendarMonth
    let weeks: [[CalendarDay]]
    let chargesByDay: [CalendarDay: [Charge]]
    let model: OverviewModel
    let onEdit: (Subscription) -> Void
    let onDrop: (ChargeDrag, CalendarDay) -> Bool

    init(
        model: OverviewModel,
        charges: [Charge],
        firstWeekday: Int,
        onEdit: @escaping (Subscription) -> Void,
        onDrop: @escaping (ChargeDrag, CalendarDay) -> Bool
    ) {
        self.model = model
        self.onEdit = onEdit
        self.onDrop = onDrop
        month = model.month
        weeks = model.month.weeks(startingOn: firstWeekday)
        chargesByDay = Dictionary(grouping: charges, by: \.day)
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(weeks, id: \.first) { week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self) { day in
                        DayCell(
                            day: day,
                            charges: chargesByDay[day] ?? [],
                            isInMonth: day.calendarMonth == month,
                            isToday: day == model.today,
                            isSelected: day == model.selectedDay,
                            onSelect: { select(day) },
                            onDrop: { onDrop($0, day) })
                    }
                }
            }
        }
    }

    private func select(_ day: CalendarDay) {
        if let charges = chargesByDay[day], charges.count == 1 {
            onEdit(charges[0].subscription)
        } else {
            model.toggleSelection(of: day)
        }
    }
}

private struct DayCell: View {
    let day: CalendarDay
    let charges: [Charge]
    let isInMonth: Bool
    let isToday: Bool
    let isSelected: Bool
    let onSelect: () -> Void
    let onDrop: (ChargeDrag) -> Bool

    @State private var isHovered = false
    @State private var isTargeted = false
    @Environment(\.palette) private var palette

    var body: some View {
        Group {
            if charges.isEmpty {
                plainDay
            } else {
                chargeDay
                    .chargeControl(charges[0], label: "\(day.longLabel), \(names)", action: onSelect)
                    .onHover { isHovered = $0 }
                    .help(names)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 36)
        .background(isTargeted ? palette.border : .clear, in: palette.shape(10))
        .contentShape(.rect)
        .dropDestination(for: ChargeDrag.self) { drags, _ in
            drags.first.map(onDrop) ?? false
        } isTargeted: {
            isTargeted = $0
        }
    }

    private var names: String {
        charges.map(\.subscription.name).formatted(.list(type: .and))
    }

    private var plainDay: some View {
        Text(String(day.day))
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(isToday ? palette.accentText : isInMonth ? palette.text : palette.mutedText.opacity(0.55))
            .frame(width: 26, height: 26)
            .background(isToday ? palette.accent : .clear, in: palette.shape(13))
    }

    private var chargeDay: some View {
        ZStack {
            if charges.count > 1 {
                SubscriptionIcon(charges[1].subscription, size: 27)
                    .rotationEffect(.degrees(10))
                    .offset(x: 4, y: -2)
            }
            SubscriptionIcon(charges[0].subscription, size: 27)
                .rotationEffect(.degrees(-6))
                .shadow(color: .black.opacity(0.14), radius: 3, y: 1.5)
        }
        .overlay(alignment: .bottomTrailing) { dayBadge.offset(x: 6, y: 4) }
        .scaleEffect(isHovered || isSelected ? 1.12 : 1)
        .animation(.snappy(duration: 0.18), value: isHovered || isSelected)
        .contentShape(.rect)
    }

    private var dayBadge: some View {
        let isInverted = isToday || isSelected
        return Text(String(day.day))
            .font(.system(size: 8.5, weight: .semibold))
            .foregroundStyle(isInverted ? palette.accentText : palette.text)
            .padding(.horizontal, 3.5)
            .frame(minWidth: 14, minHeight: 13)
            .background(isInverted ? palette.accent : palette.badge, in: palette.shape(100))
            .shadow(color: .black.opacity(0.16), radius: 1.5, y: 0.5)
    }
}
