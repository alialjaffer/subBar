import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
final class EditorCalendarDrawer: Box {
    private static let gridHeight = 30 * CalendarMonth.maximumWeeks

    private let selection: CalendarDay
    private let minimum: CalendarDay?
    private let firstWeekday: Int
    private let onPick: @MainActor (CalendarDay) -> Void
    private let content = Box(.vertical, spacing: 4)
    private let title = Label("").css("text-13-semibold")
    private let chevron = RotatedScaled(Icon(IconName.chevronDown.resourceName, pixelSize: 9).css("secondary")).align(vertical: .center)
    private var month: CalendarMonth
    private var isPickingMonth = false

    init(
        selection: CalendarDay, minimum: CalendarDay?, firstWeekday: Int,
        onPick: @escaping @MainActor (CalendarDay) -> Void
    ) {
        self.selection = selection
        self.minimum = minimum
        self.firstWeekday = firstWeekday
        self.onPick = onPick
        month = selection.calendarMonth
        super.init(.vertical, spacing: 6)
        css("calendar-popover")
        append(header())
        append(content.sizeRequest(height: Self.gridHeight))
        refreshTitle()
        showDays()
    }

    private func header() -> Widget {
        let monthButton = Button(child: Box(.horizontal, spacing: 5, children: [title, chevron]).align(vertical: .center), onClick: { [weak self] in
            self?.togglePicker()
        })
        .css("calendar-month-button")
        .sizeRequest(height: 28)
        .accessibleLabel("Choose a month and year")
        let previous = iconButton(.chevronLeft, label: "Previous month") { [weak self] in self?.shift(-1) }
        let next = iconButton(.chevronRight, label: "Next month") { [weak self] in self?.shift(1) }
        let hidden = editorVisibility(Box(.horizontal, children: [previous, next])) { [weak self] in
            self?.isPickingMonth == false
        }
        return Box(.horizontal, children: [monthButton, Box(.horizontal).hexpand(), hidden])
            .align(vertical: .center)
            .sizeRequest(height: 30)
    }

    private func refreshTitle() {
        title.setText("\(month.name) \(String(month.year))")
        chevron.setTransform(angleDegrees: isPickingMonth ? 180 : 0, scale: 1)
    }

    private func togglePicker() {
        isPickingMonth.toggle()
        refreshTitle()
        if isPickingMonth {
            showPicker()
        } else {
            showDays()
        }
    }

    private func shift(_ months: Int) {
        month = month.adding(months: months)
        refreshTitle()
        showDays()
    }

    private func showPicker() {
        content.removeAll()
        content.append(EditorMonthPicker(selection: month) { [weak self] picked in
            self?.pickMonth(picked)
        })
    }

    private func pickMonth(_ picked: CalendarMonth) {
        month = picked
        isPickingMonth = false
        refreshTitle()
        showDays()
    }

    private func showDays() {
        content.removeAll()
        for week in month.weeks(startingOn: firstWeekday) {
            content.append(Box(.horizontal, children: week.map(cell)))
        }
    }

    private func cell(_ day: CalendarDay) -> Widget {
        let isSelected = day == selection
        let isAllowed = minimum.map { day >= $0 } ?? true
        let label = Label(String(day.day)).css("text-12-medium").xalign(0.5)
        let button = Button(child: label) { [onPick] in onPick(day) }
            .css("day-cell")
            .sizeRequest(height: 26)
            .hexpand()
            .accessibleLabel(day.longLabel)
        EditorCSS.set("selected", on: button, isSelected)
        EditorCSS.set("outside", on: button, day.calendarMonth != month)
        EditorCSS.set("disabled", on: button, !isAllowed)
        return button.sensitive(isAllowed)
    }
}

@MainActor
func editorCalendarDrawer(
    selection: CalendarDay, minimum: CalendarDay?, firstWeekday: Int,
    onPick: @escaping @MainActor (CalendarDay) -> Void
) -> Widget {
    EditorCalendarDrawer(selection: selection, minimum: minimum, firstWeekday: firstWeekday, onPick: onPick)
}
