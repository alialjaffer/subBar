import AppKit
import Observation
import SubbarCore
import SubbarDesign

@MainActor
@Observable
public final class IconLibrary {
    private(set) var images: [Int: NSImage] = [:]

    private(set) var popular: [AppListing] = []

    private static let popularApps = [
        363_590_051, 324_684_580, 6_448_311_069, 544_007_664, 545_519_333, 1_446_075_923, 6_473_753_684,
        1_666_653_815, 1_108_187_390, 1_451_784_328,
    ]

    let catalog: any AppCatalog
    private let cache: IconCache
    @ObservationIgnored private var tinted: [TintedIcon: NSImage] = [:]

    private struct TintedIcon: Hashable {
        let id: Int
        let tint: IconTint
    }

    public init(catalog: any AppCatalog, cache: IconCache) {
        self.catalog = catalog
        self.cache = cache
    }

    func image(for id: Int, tint: IconTint?) -> NSImage? {
        guard let image = images[id], let tint else { return images[id] }
        let key = TintedIcon(id: id, tint: tint)
        if let ready = tinted[key] { return ready }
        let result = tint.apply(to: image) ?? image
        tinted[key] = result
        return result
    }

    func loadPopular() async {
        guard popular.isEmpty, let listings = try? await catalog.listings(for: Set(Self.popularApps)) else { return }
        popular = Self.popularApps.compactMap { id in listings.first { $0.id == id } }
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
