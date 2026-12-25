import GtkKit
import SubbarCore
import SubbarState

@MainActor
func monthGrid(context: AppContext, actions: OverviewActions, charges: [Charge]) -> Widget {
    let model = actions.model
    let weeks = model.month.weeks(startingOn: context.preferences.firstWeekday)
    let chargesByDay = Dictionary(grouping: charges, by: \.day)
    let grid = Grid(columnSpacing: 0, rowSpacing: 0).columnHomogeneous().rowHomogeneous()
    let height = CalendarMonth.maximumWeeks * 36 / weeks.count
    for (row, week) in weeks.enumerated() {
        for (column, day) in week.enumerated() {
            let cell = dayCell(day, charges: chargesByDay[day] ?? [], context: context, actions: actions)
            grid.attach(
                Box(.vertical, children: [cell.vexpand()]).sizeRequest(height: height), column: column, row: row)
        }
    }
    return grid
}
