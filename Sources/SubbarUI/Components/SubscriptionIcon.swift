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
        IconTile(name: name, image: image, size: size, isThemed: followsTheme, isRound: isRound)
            .modifier(BadgeOverlay(text: badge, iconSize: size))
    }

    private var image: Image? {
        appID.flatMap { icons.image(for: $0, tint: followsTheme ? palette.iconTint : nil) }.map(Image.init(nsImage:))
    }
}

extension SubscriptionIcon {
    init(_ subscription: Subscription, size: CGFloat, isRound: Bool = false) {
        self.init(name: subscription.name, appID: subscription.appID, badge: subscription.badge, size: size,
            isRound: isRound)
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
