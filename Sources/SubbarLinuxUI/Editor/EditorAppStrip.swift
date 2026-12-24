import GtkKit
import SubbarCore

@MainActor
func editorAppStrip(
    model: EditorModel,
    source: @escaping @MainActor () -> [AppListing],
    onPick: @escaping @MainActor (AppListing) -> Void
) -> Widget {
    Live { () -> Widget in
        let listings = source()
        var items: [(id: Int, button: Button)] = []
        let row = Box(.horizontal, spacing: 12)
        for listing in listings {
            let icon = editorListingIcon(model: model, listing: listing, size: 46)
            let label = Label(listing.brandName).css("text-10-5", "secondary").ellipsize(.end).sizeRequest(width: 58)
            let content = Box(.vertical, spacing: 5, children: [icon, label]).align(horizontal: .center)
            let button = Button(child: content) { onPick(listing) }
                .css("theme-swatch")
                .tooltip(listing.title)
                .accessibleLabel(listing.title)
            items.append((listing.id, button))
            row.append(button)
        }
        row.margin(top: 4, leading: 22, bottom: 4, trailing: 22)
        row.bind { _ in
            let selected = model.shape.appID
            for item in items {
                EditorCSS.set("selected", on: item.button, item.id == selected)
            }
        }
        return ScrollArea(row, horizontal: true).sizeRequest(height: 76)
    }
}
