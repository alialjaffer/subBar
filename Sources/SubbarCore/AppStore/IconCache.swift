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

    public func download(_ ids: Set<Int>, onIcon: @Sendable (Int, Data) async -> Void) async throws {
        guard !ids.isEmpty else { return }
        let listings = try await catalog.listings(for: ids)
        try Task.checkCancellation()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let catalog = catalog
        let results = listings.results(limit: HTTPClient.connectionsPerHost) { listing in
            (listing.id, try? await catalog.artwork(at: listing.artwork))
        }
        for await (id, data) in results {
            guard let data else { continue }
            try Task.checkCancellation()
            try data.write(to: file(for: id), options: .atomic)
            await onIcon(id, data)
        }
        try Task.checkCancellation()
    }

    public func removeAll(except ids: Set<Int>) {
        let kept = Set(ids.map { file(for: $0).lastPathComponent })
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where !kept.contains(file.lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func file(for id: Int) -> URL {
        folder.appending(path: "\(id).png")
    }
}
