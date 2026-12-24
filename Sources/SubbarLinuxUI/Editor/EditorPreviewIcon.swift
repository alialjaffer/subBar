import GtkKit
import SubbarCore

@MainActor
func editorPreviewIcon(model: EditorModel) -> Widget {
    Live { () -> Widget in
        let draft = model.read { $0 }
        let icon = SubscriptionIcon(
            name: draft.name.isEmpty ? "?" : draft.name,
            image: draft.appID.flatMap { model.image(for: $0) },
            badge: draft.badge,
            size: 58,
            themed: model.followsTheme,
            roundness: model.context.palette?.style.iconRoundness ?? ThemeStyle().iconRoundness)
        let tilt = model.context.palette?.style.iconTilt ?? 0
        let day = Label(String(CalendarDay(draft.firstCharge).day))
            .css("day-badge", "text-14-semibold")
            .align(horizontal: .end, vertical: .end)
        let rotated = RotatedScaled(icon, angleDegrees: -tilt)
        return Overlay(child: rotated, overlays: [day])
    }
}
