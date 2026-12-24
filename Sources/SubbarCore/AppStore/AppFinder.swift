public struct AppFinder: Sendable {
    private static let concurrentSearches = 4

    private let catalog: any AppCatalog
    private let searchesPerMinute: Int
    private let minute: Duration

    public init(catalog: any AppCatalog) {
        self.init(catalog: catalog, searchesPerMinute: 15, minute: .seconds(60))
    }

    init(catalog: any AppCatalog, searchesPerMinute: Int, minute: Duration) {
        self.catalog = catalog
        self.searchesPerMinute = searchesPerMinute
        self.minute = minute
    }

    public func find(_ names: Set<String>, onFound: @Sendable ([String: AppListing]) async -> Void) async {
        let names = names.sorted()
        for start in stride(from: 0, to: names.count, by: searchesPerMinute) {
            if start > 0 { try? await Task.sleep(for: minute) }
            guard !Task.isCancelled else { return }
            let found = await search(names[start..<min(start + searchesPerMinute, names.count)])
            if !found.isEmpty { await onFound(found) }
        }
    }

    private func search(_ names: ArraySlice<String>) async -> [String: AppListing] {
        let catalog = catalog
        return await withTaskGroup(of: (String, AppListing?).self) { group in
            var remaining = names.makeIterator()
            func startNext() {
                guard let name = remaining.next() else { return }
                group.addTask { (name, try? await catalog.search(forPlan: name).bestMatch(for: name)) }
            }
            for _ in 0..<Self.concurrentSearches { startNext() }

            var found: [String: AppListing] = [:]
            for await (name, listing) in group {
                found[name] = listing
                startNext()
            }
            return found
        }
    }
}

extension AppCatalog {
    public func search(forPlan name: String) async throws -> [AppListing] {
        try await search(UsageProvider.matching(name)?.profile.searchTerm ?? name)
    }
}

extension [AppListing] {
    public func bestMatch(for name: String) -> AppListing? {
        let provider = UsageProvider.matching(name)
        return first { listing in
            provider.map { $0.profile.appID == listing.id } ?? listing.isExactMatch(for: name)
        }
    }
}
