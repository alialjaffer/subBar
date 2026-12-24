import SubbarCore
import SwiftUI

struct IconTile: View {
    let name: String
    let image: Image?
    let size: CGFloat

    @Environment(\.palette) private var palette

    var body: some View {
        artwork
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay(shape.strokeBorder(.black.opacity(0.08), lineWidth: 0.5))
            .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
    }

    @ViewBuilder
    private var artwork: some View {
        if let image {
            image.resizable().interpolation(.high).scaledToFill()
        } else {
            Text(name.trimmingCharacters(in: .whitespaces).prefix(1).uppercased())
                .font(.system(size: size * 0.5, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(initialBackground)
        }
    }

    private var initialBackground: Color {
        let palette: [UInt32] = [0x5B6CFF, 0xE8597A, 0x1E9E7A, 0xD9822B, 0x8A5BD6, 0x2F8FCE]
        let seed = name.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % palette.count }
        return Color(hex: palette[seed])
    }
}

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
