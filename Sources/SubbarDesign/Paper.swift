import SwiftUI

package struct Paper: View {
    @Environment(\.palette) private var palette

    package init() {}

    package var body: some View {
        palette.background.overlay {
            switch palette.style.backdrop {
            case .none: EmptyView()
            case .gradient: LinearGradient(colors: palette.washes, startPoint: .topLeading, endPoint: .bottomTrailing)
            case .picture: picture
            case .wash: washed
            }
        }
    }

    @ViewBuilder
    private var picture: some View {
        if let picture = palette.picture {
            GeometryReader { proxy in
                picture
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
                    .overlay(palette.background.opacity(palette.style.pictureFade))
            }
        }
    }

    private var washed: some View {
        GeometryReader { proxy in
                    ZStack {
                        wash(0, at: UnitPoint(x: 0.95, y: 0), reach: proxy.size.width)
                wash(1, at: UnitPoint(x: 0, y: 0.28), reach: proxy.size.width)
                wash(2, at: UnitPoint(x: 1, y: 0.72), reach: proxy.size.width)
                wash(3, at: UnitPoint(x: 0.1, y: 1.05), reach: proxy.size.width * 0.8)
                        if let grain = Self.grain {
                            Image(decorative: grain, scale: 2).resizable(resizingMode: .tile)
                                .opacity(palette.isLight ? 0.025 : 0.035)
                        }
                    }
        }
    }

    private func wash(_ pigment: Int, at center: UnitPoint, reach: CGFloat) -> some View {
        let color = palette.washes[pigment % palette.washes.count]
        return RadialGradient(
            colors: [color.opacity(palette.isLight ? 0.6 : 0.22), color.opacity(palette.isLight ? 0.28 : 0.1), .clear],
            center: center, startRadius: 0, endRadius: reach * 0.95)
    }

    private static let grain: CGImage? = {
        let side = 256
        var random = SeededGenerator(seed: 7)
        let pixels = Data((0..<side * side).map { _ in UInt8.random(in: 0...255, using: &random) })
        guard let provider = CGDataProvider(data: pixels as CFData) else { return nil }
        return CGImage(
            width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [], provider: provider, decode: nil,
            shouldInterpolate: false, intent: .defaultIntent)
    }()
}

private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: Int) { state = UInt64(bitPattern: Int64(seed)) }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
