import GtkKit
import SubbarLinuxUI

@MainActor
enum RowsPreview {
    static func build(_ context: AppContext) -> Widget {
        let subscriptions = context.store.subscriptions
        let rows = subscriptions.enumerated().map { index, subscription in
            subscriptionRow(
                subscription, detail: "Monthly", context: context, isPaid: index.isMultiple(of: 2)
            ) {}
        }
        return Box(.vertical, spacing: 4, children: rows).margin(12)
    }
}
