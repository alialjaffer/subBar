import SubbarDesign
import SwiftUI

struct BindingRings: View {
    static let overhang: CGFloat = 11

    private static let height: CGFloat = 26
    private static let holeCenter: CGFloat = 18.5
    private static let sideMargin: CGFloat = 24

    @Environment(\.palette) private var palette

    var body: some View {
        Canvas { context, size in
            let isBrush = palette.style.rings == .brush
            let count = isBrush ? 9 : 11
            let spacing = (size.width - Self.sideMargin * 2) / CGFloat(count - 1)
            for index in 0..<count {
                let x = Self.sideMargin + spacing * CGFloat(index)
                if isBrush {
                    drawPaintedRing(at: x, index: index, in: context)
                } else {
                    drawWireRing(at: x, in: context)
                }
            }
        }
        .frame(height: Self.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawWireRing(at x: CGFloat, in context: GraphicsContext) {
        let hole = Path(ellipseIn: CGRect(x: x - 5.5, y: Self.holeCenter - 4, width: 11, height: 8))
        context.fill(hole, with: .color(Color(hex: palette.isLight ? 0x5A5A60 : 0x08080A)))
        var inside = context
        inside.clip(to: hole)
        inside.fill(
            Path(ellipseIn: CGRect(x: x - 5.5, y: Self.holeCenter - 1.6, width: 11, height: 8)),
            with: .color(Color(hex: palette.isLight ? 0x8C8C93 : 0x1C1C20)))
        context.stroke(
            Path { $0.addArc(
                center: CGPoint(x: x, y: Self.holeCenter), radius: 5.4,
                startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false) },
            with: .color(.white.opacity(palette.isLight ? 0.9 : 0.12)), lineWidth: 0.6)

        for offset in [-2.1, 2.1] as [CGFloat] {
            let wire = CGRect(x: x + offset - 1.35, y: 1.5, width: 2.7, height: Self.holeCenter - 0.5)
            let shape = Path(roundedRect: wire, cornerRadius: 1.35)
            var shaded = context
            shaded.addFilter(.shadow(color: .black.opacity(0.3), radius: 1.1, x: 0.9, y: 1))
            shaded.fill(shape, with: .color(Color(hex: 0x8A8A90)))
            context.fill(
                shape,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Color(hex: 0x77777E), location: 0),
                        .init(color: Color(hex: 0xFDFDFF), location: 0.36),
                        .init(color: Color(hex: 0xC4C4CB), location: 0.62),
                        .init(color: Color(hex: 0x5F5F66), location: 1),
                    ]),
                    startPoint: CGPoint(x: wire.minX, y: 0), endPoint: CGPoint(x: wire.maxX, y: 0)))
            context.fill(
                shape,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: .black.opacity(0.42), location: 0),
                        .init(color: .white.opacity(0.35), location: 0.2),
                        .init(color: .clear, location: 0.45),
                        .init(color: .black.opacity(0.5), location: 1),
                    ]),
                    startPoint: CGPoint(x: 0, y: wire.minY), endPoint: CGPoint(x: 0, y: wire.maxY)))
            if let tint = palette.ringColor {
                var colored = context
                colored.blendMode = .color
                colored.fill(shape, with: .color(tint))
            }
        }
    }

    private func drawPaintedRing(at x: CGFloat, index: Int, in context: GraphicsContext) {
        var random = SeededGenerator(seed: index + 90)
        let hole = CGRect(x: x - 5, y: Self.holeCenter - 3.6, width: 10, height: 7.2)
        context.fill(BrushStroke(seed: index + 60).path(in: hole), with: .color(palette.shadow.opacity(palette.isLight ? 0.2 : 0.5)))

        let length = Self.holeCenter - 0.5 + CGFloat.random(in: -0.8...0.8, using: &random)
        let stroke = BrushStroke(seed: index + 30)
        let bounds = CGRect(x: 0, y: 0, width: length, height: 4.6)
        var ink = context
        ink.translateBy(x: x + 2.3, y: 1)
        ink.rotate(by: .degrees(90 + Double.random(in: -3.5...3.5, using: &random)))
        ink.fill(stroke.path(in: bounds), with: .color(palette.ringColor ?? (palette.isLight ? palette.text : palette.highlight)))
        ink.clip(to: stroke.path(in: bounds))
        ink.stroke(
            stroke.bristles(in: bounds), with: .color(palette.background.opacity(palette.isLight ? 0.32 : 0.25)),
            lineWidth: 0.5)
    }
}
