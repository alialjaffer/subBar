import SubbarCore
import SubbarDesign
import SwiftUI

struct SubscriptionIcon: View {
    let name: String
    let appID: Int?
    var badge: String?
    let size: CGFloat

    @Environment(IconLibrary.self) private var icons

    var body: some View {
        IconTile(name: name, image: appID.flatMap { icons.images[$0] }.map(Image.init(nsImage:)), size: size)
            .modifier(BadgeOverlay(text: badge, iconSize: size))
    }
}

extension SubscriptionIcon {
    init(_ subscription: Subscription, size: CGFloat) {
        self.init(name: subscription.name, appID: subscription.appID, badge: subscription.badge, size: size)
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
