import AppKit
import SubbarDesign

struct TintedIcons {
    static let keptTints = 3

    private var byTint: [(tint: IconTint, images: [Int: NSImage])] = []

    var count: Int { byTint.map(\.images.count).reduce(0, +) }

    mutating func image(for id: Int, tint: IconTint, make: () -> NSImage) -> NSImage {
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
