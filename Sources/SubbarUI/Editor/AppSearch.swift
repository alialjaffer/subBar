import Observation
import SubbarCore

@MainActor
@Observable
final class AppSearch {
    private(set) var results: [AppListing] = []
    private(set) var hasFailed = false

    private static let typingPause = Duration.milliseconds(400)

    func update(for name: String, in catalog: any AppCatalog) async {
        let term = name.trimmingCharacters(in: .whitespaces)
        guard term.count >= 2 else {
            results = []
            hasFailed = false
            return
        }
        do {
            try await Task.sleep(for: Self.typingPause)
            let found = try await catalog.search(UsageProvider.matching(term)?.profile.searchTerm ?? term)
            try Task.checkCancellation()
            results = found
            hasFailed = false
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            hasFailed = true
        }
    }
}
