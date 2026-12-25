import Foundation
import Observation
import SubbarCore

public protocol IconImage {
    init?(data: Data)
    func tinted(_ tint: IconTint) -> Self?
}

@MainActor
@Observable
public final class IconLibrary<Image: IconImage> {
    package private(set) var images: [Int: Image] = [:]

    package private(set) var popular: [AppListing] = []

    private static var popularApps: [Int] {
        [
            363_590_051, 324_684_580, 6_448_311_069, 544_007_664, 545_519_333, 1_446_075_923, 6_473_753_684,
            1_666_653_815, 1_108_187_390, 1_451_784_328,
        ]
    }

    package let catalog: any AppCatalog
    private let cache: IconCache
    @ObservationIgnored private var tinted = TintedIcons<Image>()

    public init(catalog: any AppCatalog, cache: IconCache) {
        self.catalog = catalog
        self.cache = cache
    }

    package func image(for id: Int, tint: IconTint?) -> Image? {
        guard let image = images[id], let tint else { return images[id] }
        return tinted.image(for: id, tint: tint) { image.tinted(tint) ?? image }
    }

    package func loadPopular() async {
        guard popular.isEmpty, let listings = try? await catalog.listings(for: Set(Self.popularApps)) else { return }
        popular = Self.popularApps.compactMap { id in listings.first { $0.id == id } }
    }

    package func sync(with ids: Set<Int>) async -> Bool {
        images = images.filter { ids.contains($0.key) }
        await cache.removeAll(except: ids)
        add(await cache.stored(ids.subtracting(images.keys)))
        return await download(ids)
    }

    package func load(_ ids: Set<Int>) async -> Bool {
        let missing = ids.subtracting(images.keys)
        guard !missing.isEmpty else { return true }
        add(await cache.stored(missing))
        return await download(ids)
    }

    private func download(_ ids: Set<Int>) async -> Bool {
        do {
            try await cache.download(ids.subtracting(images.keys)) { id, data in await self.received(id, data) }
        } catch {
            return false
        }
        return ids.isSubset(of: images.keys)
    }

    private func received(_ id: Int, _ data: Data) {
        guard !Task.isCancelled else { return }
        add([id: data])
    }

    private func add(_ icons: [Int: Data]) {
        guard !icons.isEmpty else { return }
        for (id, data) in icons {
            tinted.forget(id)
            if let image = Image(data: data) { images[id] = image }
        }
    }
}
