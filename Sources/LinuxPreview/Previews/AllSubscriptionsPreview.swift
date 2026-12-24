import GtkKit
import SubbarLinuxStyle
import SubbarLinuxUI

@MainActor
enum AllSubscriptionsPreview {
    static func build(_ context: AppContext) -> Widget {
        guard let palette = context.palette else { return Label("No theme") }
        return AllSubscriptionsScreen(
            subscriptions: ListsPreviewData.subscriptions(),
            today: ListsPreviewData.today,
            context: context,
            palette: palette,
            onEdit: { ListsPreviewData.log("edit \($0.name)") },
            onAdd: { ListsPreviewData.log("add") },
            onClose: { ListsPreviewData.log("close") })
    }
}
