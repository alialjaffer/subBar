import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func overviewUsageSlot(context: AppContext, actions: OverviewActions) -> Widget {
    Live { [context, actions] in
        let subscriptions = context.store.trackedSubscriptions
        guard !subscriptions.isEmpty else { return Box() }
        return usageSection(subscriptions, context: context, actions: actions)
    }
}

@MainActor
private func usageSection(_ subscriptions: [Subscription], context: AppContext, actions: OverviewActions) -> Widget {
    let visibleRows = min(subscriptions.count, 3)
    let rows = subscriptions.map { usageRow($0, context: context, actions: actions) }
    let header = Box(.horizontal, children: [
        Label("AI limits").css("title-16").xalign(0).hexpand(),
        Label("Remaining").css("text-11-medium", "secondary"),
    ])
    .sizeRequest(height: 26)
    let list = ScrollArea(Box(.vertical, spacing: 0, children: rows))
        .sizeRequest(height: visibleRows * 46)
    return Box(.vertical, children: [header, list])
        .margin(top: 24, leading: 22, bottom: 0, trailing: 22)
}

@MainActor
private func usageRow(_ subscription: Subscription, context: AppContext, actions: OverviewActions) -> Widget {
    let reading = subscription.usageAccount.flatMap { context.usage.readings[$0] }
    let readings = readingWidgets(reading, context: context)
    let row = Box(.horizontal, spacing: 14, children: [subscriptionIcon(subscription, size: 30, context: context)] + readings)
        .sizeRequest(height: 46)
    return Button(child: row) { actions.edit(subscription) }
        .accessibleLabel(subscription.name)
        .tooltip(subscription.name)
}

@MainActor
private func readingWidgets(_ reading: UsageMonitor.Reading?, context: AppContext) -> [Widget] {
    switch reading {
    case .report(let report):
        var widgets: [Widget] = []
        if let balance = report.balance {
            widgets.append(balanceBox(balance, context: context))
        }
        widgets.append(contentsOf: report.meters.map { meterBox($0, palette: context.palette) })
        return widgets
    case .problem(let message):
        return [Label(message).css("text-11", "secondary").wrap().xalign(0).hexpand()]
    case nil:
        return [Spinner().spinning().hexpand()]
    }
}

@MainActor
private func balanceBox(_ balance: UsageReport.Balance, context: AppContext) -> Widget {
    let amount = context.currency.format.string(balance.amount, in: balance.currency)
    return Box(.vertical, spacing: 2, children: [
        Label("Balance").css("text-10-5", "secondary").xalign(0),
        Label(amount).css(classes: balance.amount <= 0 ? ["figure-14", "critical-text"] : ["figure-14"]).xalign(0),
    ])
    .hexpand()
    .align(horizontal: .fill)
}
