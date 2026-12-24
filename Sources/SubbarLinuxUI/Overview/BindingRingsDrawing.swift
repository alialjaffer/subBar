import GtkKit
import SubbarCore

@MainActor
struct BindingRingsDrawing {
    static let height = 26.0
    static let overhang = 11.0

    private static let count = 11
    private static let holeCenter = 18.5
    private static let sideMargin = 24.0

    let light: Bool
    let tint: HexColor?

    func draw(_ cr: Cairo, width: Double) {
        let spacing = (width - Self.sideMargin * 2) / Double(Self.count - 1)
        for index in 0..<Self.count {
            drawRing(cr, x: Self.sideMargin + spacing * Double(index))
        }
    }

    private func drawRing(_ cr: Cairo, x: Double) {
        drawHole(cr, x: x)
        drawHighlight(cr, x: x)
        for offset in [-2.1, 2.1] {
            drawWire(cr, x: x + offset)
        }
    }

    private func drawHole(_ cr: Cairo, x: Double) {
        cr.save()
        cr.translate(x: x, y: Self.holeCenter)
        cr.scale(x: 5.5, y: 4)
        cr.arc(centerX: 0, centerY: 0, radius: 1, startAngle: 0, endAngle: .pi * 2)
        cr.fill(color: RGBA(hex: light ? 0x5A5A60 : 0x08080A), preserve: true)
        cr.clipPath()
        cr.newPath()
        cr.arc(centerX: 0, centerY: 0.6, radius: 1, startAngle: 0, endAngle: .pi * 2)
        cr.fill(color: RGBA(hex: light ? 0x8C8C93 : 0x1C1C20))
        cr.restore()
    }

    private func drawHighlight(_ cr: Cairo, x: Double) {
        cr.save()
        cr.translate(x: x, y: Self.holeCenter)
        cr.newPath()
        cr.arc(
            centerX: 0, centerY: 0, radius: 5.4,
            startAngle: 20 * .pi / 180, endAngle: 160 * .pi / 180)
        cr.stroke(color: RGBA(hex: 0xFFFFFF, alpha: light ? 0.9 : 0.12), width: 0.6, cap: .round)
        cr.restore()
    }

    private func drawWire(_ cr: Cairo, x: Double) {
        let left = x - 1.35
        let top = 1.5
        let width = 2.7
        let height = Self.holeCenter - 0.5
        cr.roundedRectangle(x: left, y: top, width: width, height: height, radius: 1.35)
        cr.fillLinearGradient(
            fromX: left, fromY: 0, toX: left + width, toY: 0,
            stops: [
                GradientStop(position: 0, color: RGBA(hex: 0x77777E)),
                GradientStop(position: 0.36, color: RGBA(hex: 0xFDFDFF)),
                GradientStop(position: 0.62, color: RGBA(hex: 0xC4C4CB)),
                GradientStop(position: 1, color: RGBA(hex: 0x5F5F66)),
            ], preserve: true)
        cr.fillLinearGradient(
            fromX: 0, fromY: top, toX: 0, toY: top + height,
            stops: [
                GradientStop(position: 0, color: RGBA(hex: 0x000000, alpha: 0.42)),
                GradientStop(position: 0.2, color: RGBA(hex: 0xFFFFFF, alpha: 0.35)),
                GradientStop(position: 0.45, color: RGBA(hex: 0xFFFFFF, alpha: 0)),
                GradientStop(position: 1, color: RGBA(hex: 0x000000, alpha: 0.5)),
            ], preserve: true)
        if let tint {
            cr.fill(color: tint.rgba(alpha: 0.5), preserve: true)
        }
        cr.newPath()
    }
}
