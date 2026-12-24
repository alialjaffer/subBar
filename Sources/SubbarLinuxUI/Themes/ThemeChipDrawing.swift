import GtkKit
import SubbarCore

@MainActor
enum ThemeChipDrawing {
    static func draw(_ cr: Cairo, width: Double, height: Double, fill: HexColor, border: HexColor) {
        cr.roundedRectangle(x: 0.5, y: 0.5, width: width - 1, height: height - 1, radius: 6)
        cr.fill(color: fill.rgba, preserve: true)
        cr.stroke(color: border.rgba, width: 1)
    }
}
