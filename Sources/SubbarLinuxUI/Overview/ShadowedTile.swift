import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func shadowedTile(_ subscription: Subscription, size: Int, context: AppContext, angle: Double) -> RotatedScaled {
    let icon = subscriptionIcon(subscription, size: size, context: context)
        .margin(top: tileInset, leading: tileInset, bottom: tileInset, trailing: tileInset)
    return RotatedScaled(Overlay(child: tileShadow(size: size), overlays: [icon]), angleDegrees: angle)
}

private let tileInset = 4

@MainActor
private func tileShadow(size: Int) -> Canvas {
    let side = Double(size)
    let inset = Double(tileInset)
    return Canvas { cr, _, _ in
        for step in 0..<4 {
            let grow = Double(step) * 0.75
            cr.roundedRectangle(
                x: inset - grow, y: inset + 1.5 - grow, width: side + grow * 2, height: side + grow * 2,
                radius: 7 + grow)
            cr.fill(color: RGBA(hex: 0x000000, alpha: 0.035))
        }
    }
    .sizeRequest(width: size + tileInset * 2, height: size + tileInset * 2)
}
