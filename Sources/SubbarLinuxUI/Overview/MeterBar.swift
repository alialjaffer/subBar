import GtkKit
import SubbarLinuxStyle

@MainActor
func meterBar(fraction: Double, tint: RGBA, palette: LinuxPalette?) -> Canvas {
    let trough = palette?.meterTrough.rgba() ?? RGBA(hex: 0x3A3A40)
    return Canvas { cr, width, height in
        let clamped = min(max(fraction, 0), 1)
        let radius = min(height, width) / 2
        cr.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: radius)
        cr.fill(color: trough)
        let filled = width * clamped
        cr.roundedRectangle(x: 0, y: 0, width: filled, height: height, radius: min(radius, filled / 2))
        cr.fill(color: tint)
    }
    .sizeRequest(height: 5)
    .hexpand()
}
