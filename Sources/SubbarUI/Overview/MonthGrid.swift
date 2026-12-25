import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct MonthGrid: View {
    let month: CalendarMonth
    let weeks: [[CalendarDay]]
    let chargesByDay: [CalendarDay: [Charge]]
    let model: OverviewModel
    let onEdit: (Subscription) -> Void
    let onTogglePaid: (Charge) -> Void
    let onAdd: (CalendarDay) -> Void
    let onDrop: (ChargeDrag, CalendarDay) -> Bool

    init(
        model: OverviewModel,
        charges: [Charge],
        firstWeekday: Int,
        onEdit: @escaping (Subscription) -> Void,
        onTogglePaid: @escaping (Charge) -> Void,
        onAdd: @escaping (CalendarDay) -> Void,
        onDrop: @escaping (ChargeDrag, CalendarDay) -> Bool
    ) {
        self.model = model
        self.onEdit = onEdit
        self.onTogglePaid = onTogglePaid
        self.onAdd = onAdd
        self.onDrop = onDrop
        month = model.month
        weeks = model.month.weeks(startingOn: firstWeekday)
        chargesByDay = Dictionary(grouping: charges, by: \.day)
    }

    private static let height = CGFloat(CalendarMonth.maximumWeeks) * 36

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
                            isPaid: (chargesByDay[day] ?? []).allSatisfy { $0.isPaid(today: model.today) },
                            isSelected: day == model.selectedDay,
                            onSelect: { select(day) },
                            onEdit: { edit(day) },
                            onDrop: { onDrop($0, day) })
                    }
                }
            }
        }
        .frame(height: Self.height)
    }

    private func select(_ day: CalendarDay) {
        switch chargesByDay[day]?.count ?? 0 {
        case 0: onAdd(day)
        case 1:
            onTogglePaid(chargesByDay[day]![0])
            Haptics.tick()
        default: model.toggleSelection(of: day)
        }
    }

    private func edit(_ day: CalendarDay) {
        guard let charges = chargesByDay[day] else { return }
        if charges.count == 1 {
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
    let isPaid: Bool
    let isSelected: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onDrop: (ChargeDrag) -> Bool

    @State private var isHovered = false
    @State private var isTargeted = false
    @Environment(\.palette) private var palette

    var body: some View {
        Group {
            if charges.isEmpty {
                Button(action: onSelect) { plainDay }
                    .buttonStyle(PressableStyle(scale: 0.85))
                    .onHover { isHovered = $0 }
                    .help("Add a subscription on \(day.longLabel)")
            } else {
                chargeDay
                    .opacity(isSelected ? 0 : 1)
                    .chargeControl(charges[0], label: "\(day.longLabel), \(names)\(isPaid ? ", paid" : "")", onClick: onSelect, onEdit: onEdit)
                    .onHover { isHovered = $0 }
                    .help(hint)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            }
        }
        .animation(Motion.pop, value: charges.map(\.id))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .anchorPreference(key: DayCardAnchorKey.self, value: .bounds) { DayCardAnchors(day: isSelected ? $0 : nil) }
        .background(isTargeted ? palette.border : .clear, in: palette.shape(10))
        .contentShape(.rect)
        .dropDestination(for: ChargeDrag.self) { drags, _ in
            drags.first.map(onDrop) ?? false
        } isTargeted: {
            isTargeted = $0
            if $0 { Haptics.tick() }
        }
    }

    private var hint: String {
        guard charges.count == 1 else { return names }
        return "\(names). Click to mark as \(isPaid ? "not paid" : "paid"). Right-click to edit."
    }

    private var names: String {
        charges.map(\.subscription.name).formatted(.list(type: .and))
    }

    private var plainDay: some View {
        Text(String(day.day))
            .themedText(size: 13, weight: .medium)
            .foregroundStyle(isToday ? palette.accentText : isInMonth ? palette.text : palette.mutedText.opacity(0.55))
            .frame(width: 26, height: 26)
            .background(palette.control.opacity(isHovered && !isToday ? 1 : 0), in: palette.shape(13))
            .background(isToday ? palette.accent : .clear, in: palette.shape(13))
            .animation(Motion.fade, value: isHovered)
    }

    private var chargeDay: some View {
        ZStack {
            if charges.count > 1 {
                SubscriptionIcon(charges[1].subscription, size: 27, showsBadge: false)
                    .rotationEffect(.degrees(palette.style.iconTilt * 1.6))
                    .offset(x: 4, y: -2)
            }
            SubscriptionIcon(charges[0].subscription, size: 27)
                .rotationEffect(.degrees(-palette.style.iconTilt))
                .shadow(color: .black.opacity(0.14), radius: 3, y: 1.5)
        }
        .paidAnimation(isPaid: isPaid)
        .overlay(alignment: .bottomTrailing) { dayBadge.offset(x: 6, y: 4) }
        .scaleEffect(isHovered || isSelected ? 1.12 : 1)
        .animation(.spring(duration: 0.2, bounce: 0.35), value: isHovered || isSelected)
        .contentShape(.rect)
    }

    private var dayBadge: some View {
        let isInverted = isToday || isSelected
        return HStack(spacing: 2) {
            if isPaid {
                Image(systemName: "checkmark").font(.system(size: 6.5, weight: .heavy)).foregroundStyle(palette.good)
                    .transition(.scale(scale: 0.1).combined(with: .opacity))
            }
            Text(String(day.day)).themedText(size: 8.5, weight: .semibold)
        }
            .fixedSize()
            .foregroundStyle(isInverted ? palette.accentText : palette.text)
            .padding(.horizontal, 3.5)
            .frame(minWidth: 14, minHeight: 13)
            .background(isInverted ? palette.accent : palette.badge, in: palette.shape(100))
            .shadow(color: .black.opacity(0.16), radius: 1.5, y: 0.5)
            .animation(Motion.pop, value: isPaid)
    }
}
