import GtkKit
import SubbarCore
import SubbarLinuxUI
import SubbarState

@MainActor
enum OverviewPreview {
    static func build(_ context: AppContext) -> Widget {
        OverviewScreen(
            context: context,
            model: OverviewModel(today: CalendarDay(.now)),
            navigate: { _ in },
            toggleSide: { _ in })
    }
}
