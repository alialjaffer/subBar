import GtkKit
import SubbarLinuxStyle
import SubbarLinuxUI

@MainActor
enum StatisticsPreview {
    static func build(_ context: AppContext) -> Widget {
        guard let palette = context.palette else { return Label("No theme") }
        return StatisticsScreen(
            subscriptions: ListsPreviewData.subscriptions(),
            today: ListsPreviewData.today,
            context: context,
            palette: palette,
            onEdit: { ListsPreviewData.log("edit \($0.name)") },
            onClose: { ListsPreviewData.log("close") })
    }
}
