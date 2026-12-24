import SubbarCore
import SubbarDesign
import SwiftUI

struct MonthYearPicker: View {
    let selection: CalendarMonth
    let onPick: (CalendarMonth) -> Void

    @State private var year: Int
    @Environment(\.palette) private var palette

    init(selection: CalendarMonth, onPick: @escaping (CalendarMonth) -> Void) {
        self.selection = selection
        self.onPick = onPick
        _year = State(initialValue: selection.year)
    }

    var body: some View {
        HStack(spacing: 10) {
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(years, id: \.self) { value in
                            cell(String(value), isSelected: value == year) { year = value }.id(value)
                        }
                    }
                }
                .scrollIndicators(.never)
                .onAppear { scroller.scrollTo(year, anchor: .center) }
            }
            .frame(width: 62)
            palette.border.frame(width: 1)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 8) {
                ForEach(1...12, id: \.self) { number in
                    let month = CalendarMonth(year: year, month: number)
                    cell(month.shortName, isSelected: month == selection) { onPick(month) }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .animation(Motion.quick, value: year)
    }

    private func cell(_ label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .themedText(size: 12.5, weight: .medium)
                .foregroundStyle(isSelected ? palette.highlightText : palette.text)
                .frame(maxWidth: .infinity, minHeight: 30)
                .background(isSelected ? palette.highlight : .clear, in: palette.shape(8))
        }
        .buttonStyle(PressableStyle(scale: 0.92))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var years: ClosedRange<Int> {
        let current = CalendarDay(.now).year
        return min(2000, selection.year)...max(current + 10, selection.year)
    }
}
