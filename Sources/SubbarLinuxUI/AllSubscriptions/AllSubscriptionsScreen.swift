import GtkKit
import SubbarCore
import SubbarLinuxStyle

public final class AllSubscriptionsScreen: Box {
    public init(
        subscriptions: [Subscription],
        today: CalendarDay,
        context: AppContext,
        palette: LinuxPalette,
        onEdit: @escaping @MainActor (Subscription) -> Void,
        onAdd: @escaping @MainActor () -> Void,
        onClose: @escaping @MainActor () -> Void
    ) {
        ActivatableRowStyle.install(palette)
        let charged = subscriptions.filter(\.hasCharges)
        let header = headerBar(
            title: "All plans",
            leading: [iconButton(.chevronLeft, label: "Back", action: onClose)],
            trailing: [iconButton(.plus, label: "Add subscription", action: onAdd)])
        let summary = Live {
            let forecast = YearForecast(charged, from: today, using: context.currency.converter)
            return yearSummary(forecast: forecast, context: context, palette: palette)
        }
        .margin(top: 0, leading: 22, bottom: 0, trailing: 22)
        let list = planList(subscriptions: charged, today: today, context: context, onEdit: onEdit)
            .margin(top: 0, leading: 6, bottom: 0, trailing: 6)
        let content = Box(.vertical, spacing: 18, children: [summary, list])
            .margin(top: 20, leading: 0, bottom: 14, trailing: 0)
        super.init(.vertical, spacing: 0, children: [header, ScrollArea(content).vexpand()])
        onKey("Escape") {
            onClose()
            return true
        }
    }
}
