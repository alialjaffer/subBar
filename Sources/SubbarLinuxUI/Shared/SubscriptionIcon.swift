import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
public final class SubscriptionIcon: Widget {
    private let tile: RotatedScaled

    public init(name: String, image: PixelIcon?, badge: String?, size: Int, themed: Bool) {
        let content: Widget
        if let image, let picture = Picture(rgba: image.rgba, width: image.width, height: image.height) {
            content = picture
        } else {
            content = letterTile(name: name, size: size, themed: themed)
        }
        let tile = RotatedScaled(content.sizeRequest(width: size, height: size).css("icon-tile"))
        var overlays: [Widget] = []
        if let badge, !badge.isEmpty {
            overlays.append(Label(badge).css("day-badge", "text-8-bold").align(horizontal: .end, vertical: .start))
        }
        let overlay = Overlay(child: tile, overlays: overlays)
        self.tile = tile
        super.init(overlay.pointer)
    }

    public func pulse(paid: Bool) {
        tile.animate(duration: PaidMotion.duration) { [weak self] progress in
            let pose = PaidMotion.pose(at: progress, paid: paid)
            self?.tile.setTransform(angleDegrees: pose.angle, scale: pose.scale)
        }
    }
}

@MainActor
private func letterTile(name: String, size: Int, themed: Bool) -> Widget {
    let fill = themed ? "tile-themed" : "tile-color-\(TileStyle.colorIndex(for: name))"
    return Label(TileStyle.initial(for: name))
        .css(fill, letterClass(for: size))
        .align(horizontal: .center, vertical: .center)
}

private func letterClass(for size: Int) -> String {
    switch size {
    case ..<32: "title-14"
    case ..<40: "title-16"
    default: "title-34"
    }
}

@MainActor
public func subscriptionIcon(_ subscription: Subscription, size: Int, context: AppContext) -> SubscriptionIcon {
    let followsTheme = UserDefaults.standard.bool(forKey: PreferenceKey.iconsFollowTheme)
    let image = subscription.appID.flatMap { context.icons.image(for: $0, tint: followsTheme ? context.iconTint : nil) }
    return SubscriptionIcon(
        name: subscription.name, image: image, badge: subscription.badge, size: size, themed: followsTheme)
}
