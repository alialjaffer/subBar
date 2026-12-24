import SubbarCore
import SubbarDesign
import SwiftUI

struct CalendarDrawer: View {
    let selection: CalendarDay
    let minimum: CalendarDay?
    let onPick: (CalendarDay) -> Void

    @State private var month: CalendarMonth
    @AppStorage(PreferenceKey.firstWeekday) private var firstWeekday = PreferenceDefault.firstWeekday
    @Environment(\.palette) private var palette

    init(selection: CalendarDay, minimum: CalendarDay? = nil, onPick: @escaping (CalendarDay) -> Void) {
        self.selection = selection
        self.minimum = minimum
        self.onPick = onPick
        _month = State(initialValue: selection.calendarMonth)
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("\(month.name) \(String(month.year))").font(.system(size: 13, weight: .semibold))
                Spacer()
                IconButton(label: "Previous month", systemImage: "chevron.left") { month = month.adding(months: -1) }
                IconButton(label: "Next month", systemImage: "chevron.right") { month = month.adding(months: 1) }
            }
            ForEach(month.weeks(startingOn: firstWeekday), id: \.first) { week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self, content: cell)
                }
            }
        }
        .padding(10)
        .background(palette.card, in: palette.shape(11))
        .overlay(palette.shape(11).strokeBorder(palette.border, lineWidth: 1))
    }

    private func cell(_ day: CalendarDay) -> some View {
        let isSelected = day == selection
        let isAllowed = minimum.map { day >= $0 } ?? true
        return Button { onPick(day) } label: {
            Text(String(day.day))
                .font(.system(size: 12, weight: isSelected ? .bold : .medium))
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
