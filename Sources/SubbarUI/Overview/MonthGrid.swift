import SubbarCore
import SwiftUI

struct MonthGrid: View {
    let month: CalendarMonth
    let weeks: [[CalendarDay]]
    let chargesByDay: [CalendarDay: [Charge]]
    let model: OverviewModel

    init(model: OverviewModel, charges: [Charge], firstWeekday: Int) {
        self.model = model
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
                            isSelected: day == model.selectedDay
                        ) { model.toggleSelection(of: day) }
                    }
                }
            }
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

    @State private var isHovered = false

    var body: some View {
        Group {
            if charges.isEmpty {
                plainDay
            } else {
                Button(action: onSelect) { chargeDay }
                    .buttonStyle(.plain)
                    .onHover { isHovered = $0 }
                    .help(names)
                    .accessibilityLabel("\(day.longLabel), \(names)")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 36)
    }

    private var names: String {
        charges.map(\.subscription.name).formatted(.list(type: .and))
    }

    private var plainDay: some View {
        Text(String(day.day))
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(isToday ? AnyShapeStyle(Theme.panel) : AnyShapeStyle(isInMonth ? .primary : .quaternary))
            .frame(width: 26, height: 26)
            .background(isToday ? Color.primary : .clear, in: .circle)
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
            .foregroundStyle(isInverted ? Theme.panel : .primary)
            .padding(.horizontal, 3.5)
            .frame(minWidth: 14, minHeight: 13)
            .background(isInverted ? Color.primary : Theme.badge, in: .capsule)
            .shadow(color: .black.opacity(0.16), radius: 1.5, y: 0.5)
    }
}
