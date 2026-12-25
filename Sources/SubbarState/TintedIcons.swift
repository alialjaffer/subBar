import SubbarCore

package struct TintedIcons<Image: IconImage> {
    package static var keptTints: Int { 3 }

    private var byTint: [(tint: IconTint, images: [Int: Image])] = []

    package var count: Int { byTint.map(\.images.count).reduce(0, +) }

    package mutating func forget(_ id: Int) {
        for index in byTint.indices { byTint[index].images[id] = nil }
    }

    package mutating func image(for id: Int, tint: IconTint, make: () -> Image) -> Image {
        if let index = byTint.firstIndex(where: { $0.tint == tint }) {
            if let ready = byTint[index].images[id] { return ready }
            let image = make()
            byTint[index].images[id] = image
            return image
        }
        let image = make()
        byTint = byTint.suffix(Self.keptTints - 1) + [(tint, [id: image])]
        return image
    }
}
