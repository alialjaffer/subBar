import GtkKit
import SubbarCore
import SubbarState

@MainActor
func monthGrid(context: AppContext, actions: OverviewActions, charges: [Charge]) -> Widget {
    let model = actions.model
    let weeks = model.month.weeks(startingOn: OverviewPreferences.firstWeekday)
    let chargesByDay = Dictionary(grouping: charges, by: \.day)
    let grid = Grid(columnSpacing: 0, rowSpacing: 0).columnHomogeneous().rowHomogeneous()
    for row in 0..<CalendarMonth.maximumWeeks {
        for column in 0..<7 {
            let cell: Widget
            if row < weeks.count {
                let day = weeks[row][column]
                cell = dayCell(day, charges: chargesByDay[day] ?? [], context: context, actions: actions)
            } else {
                cell = Box()
            }
            let slot = Box(.vertical, children: [cell.vexpand()]).sizeRequest(height: 36)
            grid.attach(slot, column: column, row: row)
        }
    }
    return grid
}
