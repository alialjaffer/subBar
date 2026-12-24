import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct SubscriptionIcon: View {
    let name: String
    let appID: Int?
    var badge: String?
    let size: CGFloat
    var isRound = false

    @Environment(IconLibrary.self) private var icons
    @Environment(\.palette) private var palette
    @AppStorage(PreferenceKey.iconsFollowTheme) private var followsTheme = false

    var body: some View {
        IconTile(
            name: name, image: image.map(Image.init(nsImage:)), size: size, isThemed: followsTheme, isRound: isRound,
            edge: isRound || abs(palette.style.iconRoundness - ThemeStyle().iconRoundness) > 0.03 ? image.flatMap(IconEdges.color) : nil)
            .modifier(BadgeOverlay(text: badge, iconSize: size))
    }

    private var image: NSImage? {
        appID.flatMap { icons.image(for: $0, tint: followsTheme ? palette.iconTint : nil) }
    }
}

extension SubscriptionIcon {
    init(_ subscription: Subscription, size: CGFloat, isRound: Bool = false, showsBadge: Bool = true) {
        self.init(
            name: subscription.name, appID: subscription.appID, badge: showsBadge ? subscription.badge : nil,
            size: size, isRound: isRound)
    }
}

struct ListingIcon: View {
    let listing: AppListing
    let size: CGFloat

    var body: some View {
        AsyncImage(url: listing.artwork) { phase in
            IconTile(name: listing.title, image: phase.image, size: size)
        }
    }
}
