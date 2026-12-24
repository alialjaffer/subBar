import CoreGraphics
import SubbarCore
import SwiftUI

package struct HorizonColors: Hashable, Sendable {
    let planet: HexColor
    let rim: HexColor
    let star: HexColor
    let sky: HexColor

    package init(_ colors: ThemeColors) {
        planet = colors.horizon ?? colors.accent
        rim = colors.rim ?? colors.good
        star = colors.text
        sky = colors.background
    }
}

package struct Horizon: Hashable, Sendable {
    package let width: Int
    package let height: Int
    let center: CGPoint
    let radius: Double

    package init(width: Int, height: Int, center: CGPoint, radius: Double) {
        self.width = width
        self.height = height
        self.center = center
        self.radius = radius
    }

    package func image(_ colors: HorizonColors) -> CGImage? {
        var random = SeededGenerator(state: 0x5EED)
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        for y in 0..<height {
            for x in 0..<width {
                let distance = hypot(Double(x) - center.x, Double(y) - center.y) - radius
                let chance = Double.random(in: 0..<1, using: &random)
                let shade = Double.random(in: 0..<1, using: &random)
                guard let (color, opacity) = pixel(at: distance, chance: chance, shade: shade, colors) else { continue }
                let index = (y * width + x) * 4
                pixels[index] = UInt8(Double(color.red) * opacity)
                pixels[index + 1] = UInt8(Double(color.green) * opacity)
                pixels[index + 2] = UInt8(Double(color.blue) * opacity)
                pixels[index + 3] = UInt8(255 * opacity)
            }
        }
        guard let data = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    private func pixel(
        at distance: Double, chance: Double, shade: Double, _ colors: HorizonColors
    ) -> (HexColor, Double)? {
        let scale = radius / 100
        if distance > 0 {
            let density = 0.24 * exp(-distance / (9 * scale)) + 0.0022
            return chance < density ? (colors.star, 0.25 + 0.6 * shade) : nil
        }
        let depth = -distance / scale
        if depth < 4 + 3 * shade { return (colors.rim, depth < 3 ? 1 : 0.85) }
        let density = 0.3 + 0.6 * exp(-depth / 34)
        return (colors.planet, chance < density ? 0.95 : 0.3)
    }
}

private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

package struct HorizonBackdrop: View {
    private static let pixelSize: CGFloat = 2

    private let size: CGSize
    private let radius: Double

    @Environment(\.palette) private var palette

    package init(size: CGSize, radius: Double) {
        self.size = size
        self.radius = radius
    }

    package var body: some View {
        if let colors = palette.horizon, let image = HorizonCache.image(horizon, colors) {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: size.width, height: size.height)
                .allowsHitTesting(false)
        }
    }

    private var horizon: Horizon {
        let width = size.width / Self.pixelSize
        let scaled = radius / Self.pixelSize
        return Horizon(
            width: Int(width), height: Int(size.height / Self.pixelSize),
            center: CGPoint(x: width + scaled * 0.17, y: scaled * -0.39), radius: scaled)
    }
}

@MainActor
private enum HorizonCache {
    private struct Key: Hashable {
        let horizon: Horizon
        let colors: HorizonColors
    }

    private static var images: [Key: CGImage] = [:]

    static func image(_ horizon: Horizon, _ colors: HorizonColors) -> CGImage? {
        let key = Key(horizon: horizon, colors: colors)
        if let image = images[key] { return image }
        let image = horizon.image(colors)
        images[key] = image
        return image
    }
}
