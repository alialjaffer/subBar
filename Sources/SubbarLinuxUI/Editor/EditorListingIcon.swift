import GtkKit
import SubbarCore

@MainActor
func editorListingIcon(model: EditorModel, listing: AppListing, size: Int) -> Widget {
    SubscriptionIcon(
        name: listing.brandName,
        image: model.image(for: listing.id),
        badge: nil,
        size: size,
        themed: model.followsTheme,
        roundness: model.context.palette?.style.iconRoundness ?? ThemeStyle().iconRoundness)
}
