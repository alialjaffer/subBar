import Foundation

public actor IconCache {
    private let folder: URL
    private let catalog: any AppCatalog

    public init(folder: URL, catalog: any AppCatalog) {
        self.folder = folder
        self.catalog = catalog
    }

    public static func standard(catalog: any AppCatalog) -> IconCache {
        IconCache(folder: .subbarSupport.appending(path: "Icons"), catalog: catalog)
    }

    public func stored(_ ids: Set<Int>) -> [Int: Data] {
        ids.reduce(into: [:]) { icons, id in
            icons[id] = try? Data(contentsOf: file(for: id))
        }
    }

    public func download(_ ids: Set<Int>) async throws -> [Int: Data] {
        guard !ids.isEmpty else { return [:] }
        let listings = try await catalog.listings(for: ids)
        let icons = await fetchArtwork(for: listings)
        try Task.checkCancellation()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (id, data) in icons {
            try data.write(to: file(for: id), options: .atomic)
        }
        return icons
    }

    public func removeAll(except ids: Set<Int>) {
        let kept = Set(ids.map { file(for: $0).lastPathComponent })
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where !kept.contains(file.lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func fetchArtwork(for listings: [AppListing]) async -> [Int: Data] {
        let catalog = catalog
        var icons: [Int: Data] = [:]
        let results = listings.results(limit: HTTPClient.connectionsPerHost) { listing in
            (listing.id, try? await catalog.artwork(at: listing.artwork))
        }
        for await (id, data) in results { icons[id] = data }
        return icons
    }

    private func file(for id: Int) -> URL {
        folder.appending(path: "\(id).png")
    }
}
