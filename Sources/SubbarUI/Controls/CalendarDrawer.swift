import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct CalendarDrawer: View {
    private static let gridHeight = CGFloat(CalendarMonth.maximumWeeks) * 30

    let selection: CalendarDay
    let minimum: CalendarDay?
    let onPick: (CalendarDay) -> Void

    @State private var month: CalendarMonth
    @State private var isPickingMonth = false
    @AppStorage(PreferenceKey.firstWeekday) private var firstWeekday = PreferenceDefault.firstWeekday
    @Environment(\.palette) private var palette

    init(selection: CalendarDay, minimum: CalendarDay? = nil, onPick: @escaping (CalendarDay) -> Void) {
        self.selection = selection
        self.minimum = minimum
        self.onPick = onPick
        _month = State(initialValue: selection.calendarMonth)
    }

    var body: some View {
        VStack(spacing: 6) {
            header
            Group {
                if isPickingMonth {
                    MonthYearPicker(selection: month) { picked in
                        month = picked
                        isPickingMonth = false
                    }
                } else {
                    days
                }
            }
            .frame(height: Self.gridHeight, alignment: .top)
            .transition(.opacity)
        }
        .padding(10)
        .background(palette.card, in: palette.shape(11))
        .overlay(palette.shape(11).strokeBorder(palette.border, lineWidth: 1))
        .animation(Motion.quick, value: isPickingMonth)
    }

    private var header: some View {
        HStack {
            Button { isPickingMonth.toggle() } label: {
                HStack(spacing: 5) {
                    Text("\(month.name) \(String(month.year))").themedText(size: 13, weight: .semibold)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.secondaryText)
                        .rotationEffect(.degrees(isPickingMonth ? 180 : 0))
                }
                .padding(.horizontal, 9)
                .frame(height: 28)
                .background(palette.control, in: palette.shape(8))
            }
            .buttonStyle(PressableStyle())
            .accessibilityHint("Choose a month and year")
            Spacer()
            if !isPickingMonth {
                IconButton(label: "Previous month", systemImage: "chevron.left") { month = month.adding(months: -1) }
                IconButton(label: "Next month", systemImage: "chevron.right") { month = month.adding(months: 1) }
            }
        }
        .frame(height: 30)
    }

    private var days: some View {
        VStack(spacing: 4) {
            ForEach(month.weeks(startingOn: firstWeekday), id: \.first) { week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self, content: cell)
                }
            }
        }
    }

    private func cell(_ day: CalendarDay) -> some View {
        let isSelected = day == selection
        let isAllowed = minimum.map { day >= $0 } ?? true
        return Button { onPick(day) } label: {
            Text(String(day.day))
                .themedText(size: 12, weight: isSelected ? .bold : .medium)
                .foregroundStyle(
                    isSelected ? palette.accentText
                        : day.calendarMonth == month ? palette.text : palette.mutedText)
                .frame(width: 26, height: 26)
                .background(isSelected ? palette.accent : .clear, in: palette.shape(13))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressableStyle(scale: 0.85))
        .disabled(!isAllowed)
        .opacity(isAllowed ? 1 : 0.3)
        .accessibilityLabel(day.longLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
