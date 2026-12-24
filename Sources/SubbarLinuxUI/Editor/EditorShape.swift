import SubbarCore

struct EditorShape: Equatable {
    var openDrawer: EditorDrawer?
    var showsDetails = false
    var usage: UsageProvider?
    var category: SubscriptionCategory?
    var appID: Int?
    var hasEndDate = false
    var isConfirmingDelete = false
    var isConfirmingDiscard = false
}
