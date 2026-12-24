import GtkKit
import SubbarCore

@MainActor
enum ImportPrompt {
    static func choose(
        title: String, detail: String, rows: [(id: Subscription.ID, text: String)]
    ) async -> Set<Subscription.ID>? {
        await withCheckedContinuation { continuation in
            ImportSession(title: title, detail: detail, rows: rows) { chosen in
                continuation.resume(returning: chosen)
            }
            .start()
        }
    }
}
