import SubbarCore
import SubbarState

struct EditorShape: Equatable {
    var openDrawer: EditorDrawer?
    var showsDetails = false
    var kind: SubscriptionDraft.Kind = .subscription
    var usage: UsageProvider?
    var hasCharges = true
    var suggestedUsage: UsageProvider?
    var category: SubscriptionCategory?
    var appID: Int?
    var hasEndDate = false
    var isConfirmingDelete = false
    var isConfirmingDiscard = false
}
