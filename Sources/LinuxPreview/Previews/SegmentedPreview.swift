import GtkKit
import SubbarLinuxUI

@MainActor
enum SegmentedPreview {
    static func build(_ context: AppContext) -> Widget {
        let choice = SegmentedChoice(
            options: [(value: "day", label: "Day"), (value: "week", label: "Week"), (value: "month", label: "Month")],
            selection: "week"
        ) { _ in }
        return Box(.vertical, spacing: 10, children: [choice]).margin(16)
    }
}
