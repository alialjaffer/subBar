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
