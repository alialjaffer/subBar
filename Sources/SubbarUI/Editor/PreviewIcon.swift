import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct PreviewIcon: View {
    let draft: SubscriptionDraft

    @Environment(\.palette) private var palette

    var body: some View {
        icon
            .modifier(BadgeOverlay(text: draft.badge, iconSize: 58))
            .id(draft.appID)
            .transition(.scale(scale: 0.5).combined(with: .opacity))
            .rotationEffect(.degrees(-palette.style.iconTilt))
            .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
            .overlay(alignment: .bottomTrailing) {
                if draft.showsCharges {
                    Text(String(CalendarDay(draft.firstCharge).day))
                        .themedText(size: 14, weight: .semibold)
                        .contentTransition(.numericText())
                        .foregroundStyle(palette.text)
                        .padding(.horizontal, 6)
                        .frame(minWidth: 26, minHeight: 22)
                        .background(palette.badge, in: palette.shape(100))
                        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                        .offset(x: 9, y: 6)
                }
            }
            .animation(Motion.pop, value: draft.appID)
            .animation(Motion.quick, value: draft.firstCharge)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var icon: some View {
        if let listing = draft.listing {
            ListingIcon(listing: listing, size: 58)
        } else {
            SubscriptionIcon(name: draft.name.isEmpty ? "?" : draft.name, appID: draft.appID, size: 58)
        }
    }
}
