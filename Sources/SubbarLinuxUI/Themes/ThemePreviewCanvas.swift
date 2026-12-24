import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
func themePreviewCanvas(_ palette: LinuxPalette) -> Canvas {
    Canvas { cr, width, height in
        ThemePreviewDrawing.draw(cr, palette, width: width, height: height)
    }
    .sizeRequest(height: ThemePreviewDrawing.height)
    .hexpand()
}

@MainActor
enum ThemePreviewDrawing {
    static let height = 55

    static func draw(_ cr: Cairo, _ palette: LinuxPalette, width: Double, height: Double) {
        cr.save()
        cr.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: palette.corner(10))
        cr.clipPath()
        cr.fill(color: palette.background.rgba)
        backdrop(cr, palette, width: width, height: height)
        cr.roundedRectangle(x: 9, y: 9, width: 44, height: 7, radius: 3.5)
        cr.fill(color: palette.text.rgba)
        cr.roundedRectangle(x: 9, y: 22, width: width - 18, height: 24, radius: palette.corner(6))
        cr.fill(color: palette.card.rgba, preserve: true)
        cr.stroke(color: palette.border.rgba, width: 1)
        for (index, color) in [palette.accent, palette.good, palette.warning, palette.critical].enumerated() {
            cr.roundedRectangle(x: Double(16 + index * 15), y: 29, width: 10, height: 10, radius: 5)
            cr.fill(color: color.rgba)
        }
        cr.restore()
    }

    private static func backdrop(_ cr: Cairo, _ palette: LinuxPalette, width: Double, height: Double) {
        switch palette.style.backdrop {
        case .none, .picture:
            return
        case .gradient:
            cr.rectangle(x: 0, y: 0, width: width, height: height)
            cr.fillLinearGradient(fromX: 0, fromY: 0, toX: width, toY: height, stops: spread(palette.washes))
        case .wash:
            let spots = [(0.1, 0.1), (0.9, 0.1), (0.1, 0.9), (0.9, 0.9)]
            for (index, spot) in spots.enumerated() {
                let color = palette.washes[index % max(palette.washes.count, 1)]
                cr.rectangle(x: 0, y: 0, width: width, height: height)
                cr.fillRadialGradient(
                    centerX: width * spot.0, centerY: height * spot.1, radius: max(width, height) * 0.7,
                    stops: [
                        GradientStop(position: 0, color: color.rgba(alpha: 0.55)),
                        GradientStop(position: 1, color: color.rgba(alpha: 0)),
                    ])
            }
        }
    }

    private static func spread(_ colors: [HexColor]) -> [GradientStop] {
        guard colors.count > 1 else {
            return colors.map { GradientStop(position: 0, color: $0.rgba) }
        }
        return colors.enumerated().map { index, color in
            GradientStop(position: Double(index) / Double(colors.count - 1), color: color.rgba)
        }
    }
}
