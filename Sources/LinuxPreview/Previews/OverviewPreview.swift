import Foundation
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
            navigate: { screen in log("navigate \(screen)") },
            toggleSide: { side in log("side \(side)") })
    }

    private static func log(_ line: String) {
        FileHandle.standardError.write(Data((line + "\n").utf8))
    }
}
