import SwiftUI

package struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    package init(seed: Int) { state = UInt64(bitPattern: Int64(seed)) }

    package mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

package struct BrushStroke: Shape {
    let seed: Int

    package init(seed: Int) { self.seed = seed }

    package func path(in rect: CGRect) -> Path {
        var random = SeededGenerator(seed: seed)
        let steps = max(12, Int(rect.width / max(rect.height * 0.09, 1.6)))
        let lean = Double.random(in: -0.07...0.07, using: &random)
        var top: [CGPoint] = [], bottom: [CGPoint] = []
        for step in 0...steps {
            let position = Double(step) / Double(steps)
            let body = 0.5 * pow(max(sin(.pi * position), 0), 0.22)
            let center = 0.5 + lean * (position - 0.5)
            let x = rect.minX + rect.width * position
            let upper = center - body + Double.random(in: -0.022...0.022, using: &random)
            let lower = center + body + Double.random(in: -0.035...0.035, using: &random)
            top.append(CGPoint(x: x, y: rect.minY + rect.height * upper))
            bottom.append(CGPoint(x: x, y: rect.minY + rect.height * lower))
        }
        var path = Path()
        path.addLines(top + bottom.reversed())
        path.closeSubpath()
        return path
    }

    package func bristles(in rect: CGRect) -> Path {
        var random = SeededGenerator(seed: seed &* 31)
        var path = Path()
        for _ in 0..<max(3, Int(rect.height / 4)) {
            let y = rect.minY + rect.height * Double.random(in: 0.15...0.85, using: &random)
            let start = rect.minX + rect.width * Double.random(in: 0.02...0.4, using: &random)
            let end = rect.minX + rect.width * Double.random(in: 0.55...0.98, using: &random)
            path.move(to: CGPoint(x: start, y: y))
            path.addLine(to: CGPoint(x: end, y: y + Double.random(in: -1...1, using: &random)))
        }
        return path
    }
}

package struct PaintedSky: View {
    private struct Mark {
        let x, y, width, height: CGFloat
        let pigment: Int
        let opacity: Double
    }

    private static let marks = [
        Mark(x: -0.10, y: 0.10, width: 0.74, height: 0.27, pigment: 1, opacity: 0.75),
        Mark(x: 0.52, y: 0.02, width: 0.62, height: 0.24, pigment: 2, opacity: 0.7),
        Mark(x: -0.12, y: 0.40, width: 0.82, height: 0.25, pigment: 0, opacity: 0.6),
        Mark(x: 0.60, y: 0.36, width: 0.52, height: 0.20, pigment: 0, opacity: 0.5),
        Mark(x: 0.34, y: 0.68, width: 0.78, height: 0.15, pigment: 2, opacity: 0.65),
        Mark(x: -0.06, y: 0.72, width: 0.44, height: 0.08, pigment: 3, opacity: 0.55),
        Mark(x: 0.08, y: 0.89, width: 0.34, height: 0.04, pigment: 3, opacity: 0.5),
    ]

    private let progress: Double

    @Environment(\.palette) private var palette

    package init(progress: Double) { self.progress = progress }

    package var body: some View {
        if palette.isPainted {
            Canvas { context, size in
                for (index, mark) in Self.marks.enumerated() {
                    let rect = CGRect(
                        x: mark.x * size.width, y: mark.y * size.height,
                        width: mark.width * size.width, height: mark.height * size.height)
                    let stroke = BrushStroke(seed: index + 11)
                    let color = palette.washes[mark.pigment % palette.washes.count]
                    let strength = mark.opacity * (palette.isLight ? 1 : 0.42)
                    let path = stroke.path(in: rect)
                    context.fill(path, with: .color(color.opacity(strength)))
                    context.stroke(path, with: .color(palette.shadow.opacity(0.07)), lineWidth: 0.7)
                    var clipped = context
                    clipped.clip(to: path)
                    clipped.stroke(
                        stroke.bristles(in: rect),
                        with: .color(palette.background.opacity(palette.isLight ? 0.45 : 0.16)), lineWidth: 0.9)
                }
            }
            .overlay {
                GeometryReader { proxy in
                    Circle()
                        .fill(palette.highlight.opacity(palette.isLight ? 0.85 : 0.6))
                        .frame(width: 34, height: 34)
                        .blur(radius: 5)
                        .position(
                            x: proxy.size.width * (0.09 + 0.82 * progress),
                            y: proxy.size.height * (0.62 - 0.42 * sin(.pi * progress)))
                }
            }
            .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

package struct Paper: View {
    @Environment(\.palette) private var palette

    package init() {}

    package var body: some View {
        palette.background.overlay {
            switch palette.style.backdrop {
            case .none: EmptyView()
            case .gradient: LinearGradient(colors: palette.washes, startPoint: .topLeading, endPoint: .bottomTrailing)
            case .picture: picture
            case .paint: paint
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

    private var paint: some View {
        GeometryReader { proxy in
                    ZStack {
                        wash(0, at: UnitPoint(x: 0, y: 0), reach: proxy.size.width)
                        wash(2, at: UnitPoint(x: 1, y: 0.35), reach: proxy.size.width)
                        wash(1, at: UnitPoint(x: 0.25, y: 1), reach: proxy.size.width)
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
            colors: [color.opacity(palette.isLight ? 0.38 : 0.16), .clear],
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
