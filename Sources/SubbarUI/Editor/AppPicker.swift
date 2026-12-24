import SubbarCore
import SwiftUI

struct AppPicker: View {
    let search: AppSearch
    @Binding var query: String
    let selection: Int?
    let onSelect: (AppListing?) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Icon").font(.system(size: 12)).foregroundStyle(palette.secondaryText).frame(width: 96, alignment: .leading)
                TextField("Icon search", text: $query, prompt: Text("Search another app"))
                    .textFieldStyle(.roundedBorder)
                if selection != nil {
                    Button("Use initial") { onSelect(nil) }
                        .buttonStyle(.plain)
                        .foregroundStyle(palette.accent)
                        .font(.system(size: 11))
                }
            }
            .padding(.horizontal, Layout.margin)
            if search.results.isEmpty {
                Text(search.hasFailed ? "The App Store could not be reached" : "Type a name to find an icon")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.mutedText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(search.results) { listing in
                            ListingRow(listing: listing, isSelected: listing.id == selection) {
                                onSelect(listing)
                            }
                        }
                    }
                    .padding(.horizontal, Layout.margin - 8)
                }
            }
        }
    }
}

private struct ListingRow: View {
    let listing: AppListing
    let isSelected: Bool
    let onSelect: () -> Void

    @State private var isHovered = false
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 10) {
                ListingIcon(listing: listing, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(listing.title).font(.system(size: 12, weight: .medium))
                    Text(listing.seller).font(.system(size: 10.5)).foregroundStyle(palette.secondaryText)
                }
                .lineLimit(1)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(palette.accent)
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 40)
            .background(isHovered || isSelected ? palette.control : .clear, in: .rect(cornerRadius: 10))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
