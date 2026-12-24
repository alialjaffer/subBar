import SubbarCore
import SubbarDesign
import SwiftUI

struct AppStrip: View {
    let listings: [AppListing]
    let selection: Int?
    let onSelect: (AppListing) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(listings) { listing in
                    Button { onSelect(listing) } label: {
                        VStack(spacing: 5) {
                            ListingIcon(listing: listing, size: 46)
                                .overlay {
                                    if listing.id == selection {
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .strokeBorder(palette.accent, lineWidth: 2)
                                            .padding(-3)
                                    }
                                }
                            Text(listing.brandName)
                                .font(.system(size: 10.5))
                                .foregroundStyle(palette.secondaryText)
                                .lineLimit(1)
                                .frame(width: 58)
                        }
                    }
                    .buttonStyle(PressableStyle(scale: 0.9))
                    .help(listing.title)
                    .accessibilityLabel(listing.title)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.vertical, 4)
        }
        .scrollIndicators(.never)
        .mask {
            HStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing).frame(width: 18)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 28)
            }
        }
        .frame(height: 76)
        .animation(Motion.pop, value: listings)
    }
}
