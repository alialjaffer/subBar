import SubbarCore
import SubbarDesign
import SwiftUI
import WidgetKit

struct WidgetSurface<Content: View>: View {
    let entry: SubbarEntry
    @ViewBuilder let content: (WidgetSnapshot) -> Content

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Group {
            if let snapshot = entry.snapshot, !snapshot.subscriptions.isEmpty {
                content(snapshot)
            } else {
                Text("Add a subscription in subBar")
                    .themedText(size: 12)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(palette.text)
        .environment(\.palette, palette)
        .containerBackground(for: .widget) {
            Paper().environment(\.palette, palette)
        }
    }

    private var palette: Palette {
        guard let snapshot = entry.snapshot else { return .system }
        return Palette(colorScheme == .dark ? snapshot.dark : snapshot.light, style: snapshot.style)
    }
}

struct WidgetIcon: View {
    let subscription: Subscription
    let entry: SubbarEntry
    let size: CGFloat
    var isRound = false
    var showsBadge = true

    @Environment(\.palette) private var palette

    private var tint: IconTint? {
        entry.snapshot?.iconsFollowTheme == true ? palette.iconTint : nil
    }

    var body: some View {
        let image = entry.image(for: subscription, tint: tint)
        let isReshaped = isRound || abs(palette.style.iconRoundness - ThemeStyle().iconRoundness) > 0.03
        IconTile(
            name: subscription.name, image: image.map(Image.init(nsImage:)), size: size, isThemed: tint != nil,
            isRound: isRound, edge: isReshaped ? image.flatMap(IconEdges.color) : nil)
            .modifier(BadgeOverlay(text: showsBadge ? subscription.badge : nil, iconSize: size))
    }
}
