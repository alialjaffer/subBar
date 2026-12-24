import AppKit
import Observation
import SubbarCore

@MainActor
@Observable
public final class IconLibrary {
    private(set) var images: [Int: NSImage] = [:]

    let catalog: any AppCatalog
    private let cache: IconCache

    public init(catalog: any AppCatalog, cache: IconCache) {
        self.catalog = catalog
        self.cache = cache
    }

    func sync(with ids: Set<Int>) async {
        images = images.filter { ids.contains($0.key) }
        await cache.removeAll(except: ids)
        add(await cache.stored(ids.subtracting(images.keys)))
        guard let downloaded = try? await cache.download(ids.subtracting(images.keys)) else { return }
        add(downloaded)
    }

    private func add(_ icons: [Int: Data]) {
        images.merge(icons.compactMapValues(NSImage.init(data:))) { _, new in new }
    }
}
