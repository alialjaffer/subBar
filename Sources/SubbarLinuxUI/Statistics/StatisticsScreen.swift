import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

public final class StatisticsScreen: Box {
    public init(
        subscriptions: [Subscription],
        today: CalendarDay,
        context: AppContext,
        palette: LinuxPalette,
        onEdit: @escaping @MainActor (Subscription) -> Void,
        onClose: @escaping @MainActor () -> Void
    ) {
        ActivatableRowStyle.install(palette)
        let model = StatisticsModel(subscriptions: subscriptions, today: today)
        let header = headerBar(
            title: "Statistics",
            leading: [iconButton(.chevronLeft, label: "Back", action: onClose)])
        let total = Label("").css("title-36").ellipsize(.end).xalign(0)
        total.bind { [weak total, model, context] _ in
            let statistics = model.statistics(context.currency)
            let amount = StatisticsPresentation.amount(statistics.total, model.measure)
            total?.setText(MoneyText.string(amount, in: context.currency))
        }
        let caption = Label("").css("text-12-5", "secondary").xalign(0)
        caption.bind { [weak caption, model, context] _ in
            let statistics = model.statistics(context.currency)
            caption?.setText(StatisticsPresentation.caption(statistics, model.measure))
        }
        let totalBlock = Box(.vertical, spacing: 2, children: [total, caption]).hexpand()
        let choice = SegmentedChoice(
            options: [
                (value: StatisticsMeasure.soFar, label: "Paid so far"),
                (value: StatisticsMeasure.perYear, label: "Next 12 months"),
            ],
            selection: model.measure
        ) { [model] value in
            model.choose(value)
        }
        model.choice = choice
        let sections = Live { [model, context, palette] in
            let statistics = model.statistics(context.currency)
            return statisticsSections(
                statistics, measure: model.measure, context: context, palette: palette, onEdit: onEdit)
        }
        let footnote = Label("").css("text-11", "muted").wrap().xalign(0)
        footnote.bind { [weak footnote, model, context] _ in
            footnote?.setText(StatisticsPresentation.footnote(model.statistics(context.currency)))
        }
        let content = Box(.vertical, spacing: 24, children: [totalBlock, choice, sections, footnote])
            .margin(top: 20, leading: 22, bottom: 18, trailing: 22)
        super.init(.vertical, spacing: 0, children: [header, ScrollArea(content).vexpand()])
        onKey("Escape") {
            onClose()
            return true
        }
    }
}
