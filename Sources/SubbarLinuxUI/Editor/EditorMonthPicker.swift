import CGtk
import GtkKit
import SubbarCore

@MainActor
final class EditorMonthPicker: Box {
    private static let yearStride = 32
    private static let yearHeight = 30

    private let selection: CalendarMonth
    private let onPick: @MainActor (CalendarMonth) -> Void
    private let years = Box(.vertical, spacing: 2)
    private let months = Box(.vertical, spacing: 8)
    private var year: Int
    private var yearScroll: ScrollArea?

    init(selection: CalendarMonth, onPick: @escaping @MainActor (CalendarMonth) -> Void) {
        self.selection = selection
        self.onPick = onPick
        year = selection.year
        super.init(.horizontal, spacing: 10)
        let scroll = ScrollArea(years).sizeRequest(width: 62, height: 180)
        yearScroll = scroll
        append(scroll)
        append(Box(.vertical).css("divider").sizeRequest(width: 1))
        append(months.hexpand())
        scroll.onAppear { [weak self] in self?.scrollToYear() }
        rebuildYears()
        rebuildMonths()
    }

    private var yearRange: ClosedRange<Int> {
        let current = CalendarDay(.now).year
        return min(2000, selection.year)...max(current + 10, selection.year)
    }

    private func rebuildYears() {
        years.removeAll()
        for value in yearRange {
            let button = Button(String(value)) { [weak self] in self?.selectYear(value) }
                .css("popover-row", "text-12-5-medium")
                .sizeRequest(height: Self.yearHeight)
                .accessibleLabel(String(value))
            EditorCSS.set("selected", on: button, value == year)
            years.append(button)
        }
    }

    private func selectYear(_ value: Int) {
        year = value
        rebuildYears()
        rebuildMonths()
    }

    private func rebuildMonths() {
        months.removeAll()
        for row in 0..<4 {
            let cells = (1...3).map { column -> Widget in
                monthButton(CalendarMonth(year: year, month: row * 3 + column))
            }
            months.append(Box(.horizontal, spacing: 4, children: cells))
        }
    }

    private func monthButton(_ month: CalendarMonth) -> Widget {
        let button = Button(month.shortName) { [onPick] in onPick(month) }
            .css("popover-row", "text-12-5-medium")
            .sizeRequest(height: 30)
            .hexpand()
            .accessibleLabel(month.name)
        EditorCSS.set("selected", on: button, month == selection)
        return button
    }

    private func scrollToYear() {
        guard let yearScroll else { return }
        let index = year - yearRange.lowerBound
        let adjustment = gtk_scrolled_window_get_vadjustment(OpaquePointer(yearScroll.pointer))
        let target = Double(index * Self.yearStride - Self.yearStride * 2)
        gtk_adjustment_set_value(adjustment, max(0, target))
    }
}
