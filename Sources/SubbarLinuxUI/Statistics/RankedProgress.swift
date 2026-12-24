import GtkKit
import SubbarLinuxStyle

@MainActor
func rankedProgress(fraction: Double, isFirst: Bool, palette: LinuxPalette) -> Widget {
    var progress = 0.0
    let canvas = Canvas { cr, width, height in
        let filled = max(3, width * fraction * progress)
        cr.roundedRectangle(x: 0, y: 0, width: min(filled, width), height: height, radius: palette.corner(4))
        cr.fill(color: RGBA(isFirst ? palette.highlight : palette.border))
    }
    .sizeRequest(height: 6)
    .hexpand()
    canvas.onAppear { [weak canvas] in
        canvas?.animate(duration: 0.5) { value in
            progress = value
            canvas?.redraw()
        }
    }
    return canvas
}
