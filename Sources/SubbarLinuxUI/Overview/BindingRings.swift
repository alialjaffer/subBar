import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
func bindingRings(palette: LinuxPalette?) -> Canvas {
    let light = palette?.isLight ?? false
    let tint = palette?.rings
    return Canvas { cr, width, _ in
        BindingRingsDrawing(light: light, tint: tint).draw(cr, width: width)
    }
    .sizeRequest(height: Int(BindingRingsDrawing.height))
    .align(horizontal: .fill, vertical: .start)
}
