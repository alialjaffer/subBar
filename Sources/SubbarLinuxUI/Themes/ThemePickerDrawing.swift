import GtkKit
import SubbarCore

@MainActor
enum ThemePickerDrawing {
    static let shadeHeight = 96
    static let hueHeight = 14

    static func shade(_ cr: Cairo, width: Double, height: Double, hue: Double, saturation: Double, brightness: Double) {
        cr.save()
        cr.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: 6)
        cr.clipPath()
        cr.rectangle(x: 0, y: 0, width: width, height: height)
        cr.fill(color: HexColor(hue: hue, saturation: 1, brightness: 1).rgba)
        cr.rectangle(x: 0, y: 0, width: width, height: height)
        cr.fillLinearGradient(
            fromX: 0, fromY: 0, toX: width, toY: 0,
            stops: [
                GradientStop(position: 0, color: .white),
                GradientStop(position: 1, color: RGBA.white.withAlpha(0)),
            ])
        cr.rectangle(x: 0, y: 0, width: width, height: height)
        cr.fillLinearGradient(
            fromX: 0, fromY: 0, toX: 0, toY: height,
            stops: [
                GradientStop(position: 0, color: RGBA.black.withAlpha(0)),
                GradientStop(position: 1, color: .black),
            ])
        cr.restore()
        marker(cr, x: saturation * width, y: (1 - brightness) * height)
    }

    static func hue(_ cr: Cairo, width: Double, height: Double, hue: Double) {
        cr.save()
        cr.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: height / 2)
        cr.clipPath()
        let stops = (0...6).map { step in
            GradientStop(position: Double(step) / 6, color: HexColor(hue: Double(step) / 6, saturation: 0.85, brightness: 1).rgba)
        }
        cr.rectangle(x: 0, y: 0, width: width, height: height)
        cr.fillLinearGradient(fromX: 0, fromY: 0, toX: width, toY: 0, stops: stops)
        cr.restore()
        marker(cr, x: hue * width, y: height / 2)
    }

    private static func marker(_ cr: Cairo, x: Double, y: Double) {
        cr.arc(centerX: x, centerY: y, radius: 6, startAngle: 0, endAngle: 2 * .pi)
        cr.stroke(color: RGBA.black.withAlpha(0.5), width: 3)
        cr.arc(centerX: x, centerY: y, radius: 6, startAngle: 0, endAngle: 2 * .pi)
        cr.stroke(color: .white, width: 2)
    }
}

extension RGBA {
    func withAlpha(_ alpha: Double) -> RGBA {
        RGBA(red: red, green: green, blue: blue, alpha: alpha)
    }
}
