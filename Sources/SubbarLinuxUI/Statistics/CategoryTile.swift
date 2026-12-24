import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
func categoryTile(_ category: SubscriptionCategory, palette: LinuxPalette) -> Widget {
    let background = Canvas { cr, width, height in
        cr.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: palette.corner(8))
        cr.fill(color: RGBA(palette.control))
    }
    .sizeRequest(width: 28, height: 28)
    let icon = Icon(CategoryIcon.name(for: category).resourceName, pixelSize: 13)
        .css("secondary")
        .align(horizontal: .center, vertical: .center)
    return Overlay(child: background, overlays: [icon]).sizeRequest(width: 28, height: 28)
}
