import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
func overviewUsageSlot(context: AppContext, actions: OverviewActions) -> Widget {
    UsageSectionView(context: context) { actions.edit($0) }
}

@MainActor
final class UsageSectionView: Box {
    static let headerHeight = 26
    static let rowHeight = 46
    static let maximumVisibleRows = 3

    private let context: AppContext
    private let onEdit: @MainActor (Subscription) -> Void
    private let nowProvider: () -> Date
    private(set) var openPlanID: Subscription.ID?
    private var currentSubscriptions: [Subscription] = []
    private var currentLayout: ThemeStyle.Limits = .strip
    private weak var statusLabel: Label?
    private weak var currentStrip: LimitStrip?

    init(
        context: AppContext,
        now: @escaping () -> Date = { .now },
        onEdit: @escaping @MainActor (Subscription) -> Void
    ) {
        self.context = context
        self.nowProvider = now
        self.onEdit = onEdit
        super.init(.vertical, spacing: 0)
        append(Live { [weak self] in
            self?.buildContent() ?? Box()
        })
    }

    static func height(for count: Int, layout: ThemeStyle.Limits) -> Int {
        guard count > 0 else { return 0 }
        return switch layout {
        case .list: headerHeight + min(count, maximumVisibleRows) * rowHeight
        case .strip: headerHeight + LimitStripMetrics.height(for: count)
        }
    }

    var openPlanName: String? {
        guard currentLayout == .strip else { return nil }
        return currentSubscriptions.first { $0.id == openPlanID }?.name
    }

    func setOpenPlan(_ id: Subscription.ID?) {
        openPlanID = id
        statusLabel?.setText(openPlanName ?? "Remaining")
        currentStrip?.update(openPlan: openPlanID)
    }

    func toggleOpenPlan(_ id: Subscription.ID) {
        setOpenPlan(openPlanID == id ? nil : id)
    }

    private func buildContent() -> Widget {
        let subscriptions = context.store.trackedSubscriptions
        let palette = context.palette
        let layout = palette?.style.limits ?? .strip
        let _ = context.usage.readings
        let _ = context.currency.format
        currentSubscriptions = subscriptions
        currentLayout = layout
        guard !subscriptions.isEmpty else {
            openPlanID = nil
            statusLabel = nil
            currentStrip = nil
            return Box()
        }
        if let id = openPlanID, !subscriptions.contains(where: { $0.id == id }) {
            openPlanID = nil
        }

        let status = Label(openPlanName ?? "Remaining")
            .css("text-11-medium", "secondary")
            .ellipsize(.end)
        statusLabel = status
        let header = Box(.horizontal, children: [
            Label("AI limits").css("title-16").xalign(0).hexpand(),
            status,
        ])
        .sizeRequest(height: Self.headerHeight)

        let body: Widget
        switch layout {
        case .list:
            currentStrip = nil
            body = buildList(subscriptions, palette: palette)
        case .strip:
            let strip = LimitStrip(
                subscriptions: subscriptions,
                context: context,
                now: nowProvider(),
                palette: palette,
                openPlan: openPlanID,
                onSelect: { [weak self] id in self?.setOpenPlan(id) },
                onEdit: { [weak self] plan in self?.onEdit(plan) }
            )
            currentStrip = strip
            body = LimitStripMetrics.rowCount(for: subscriptions.count) > LimitStripMetrics.mostRows
                ? ScrollArea(strip).sizeRequest(height: LimitStripMetrics.height(for: subscriptions.count)) : strip
        }

        return Box(.vertical, children: [header, body])
            .margin(top: 24, leading: 22, bottom: 0, trailing: 22)
    }

    private func buildList(_ subscriptions: [Subscription], palette: LinuxPalette?) -> Widget {
        let visibleRows = min(subscriptions.count, Self.maximumVisibleRows)
        let rows = subscriptions.map { usageRow($0, palette: palette) }
        return ScrollArea(Box(.vertical, spacing: 0, children: rows))
            .sizeRequest(height: visibleRows * Self.rowHeight)
    }

    private func usageRow(_ subscription: Subscription, palette: LinuxPalette?) -> Widget {
        let reading = subscription.usageAccount.flatMap { context.usage.readings[$0] }
        let readings = readingWidgets(reading, of: subscription, palette: palette)
        let row = Box(.horizontal, spacing: 14, children: [subscriptionIcon(subscription, size: 30, context: context)] + readings)
            .sizeRequest(height: Self.rowHeight)
        return Button(child: row) { [weak self] in self?.onEdit(subscription) }
            .accessibleLabel(subscription.name)
            .tooltip(subscription.name)
    }

    private func readingWidgets(
        _ reading: UsageMonitor.Reading?, of subscription: Subscription, palette: LinuxPalette?
    ) -> [Widget] {
        switch reading {
        case .report(let report):
            var widgets: [Widget] = []
            if let balance = report.balance {
                widgets.append(balanceBox(balance))
            }
            widgets.append(contentsOf: subscription.listedMeters(in: report, at: nowProvider()).map {
                meterBox($0.meter, title: $0.title, palette: palette)
            })
            if let credits = report.credits {
                widgets.append(creditsBox(credits))
            }
            return widgets
        case .problem(let message):
            return [Label(message).css("text-11", "secondary").wrap().xalign(0).hexpand()]
        case nil:
            return [Spinner().spinning().hexpand()]
        }
    }

    private func balanceBox(_ balance: UsageReport.Balance) -> Widget {
        let amount = context.currency.format.string(balance.amount, in: balance.currency)
        return Box(.vertical, spacing: 2, children: [
            Label("Balance").css("text-10-5", "secondary").xalign(0),
            Label(amount).css(classes: balance.amount <= 0 ? ["figure-14", "critical-text"] : ["figure-14"]).xalign(0),
        ])
        .hexpand()
        .align(horizontal: .fill)
    }

    private func creditsBox(_ credits: UsageReport.Credits) -> Widget {
        Box(.vertical, spacing: 2, children: [
            Label("Credits").css("text-10-5", "secondary").xalign(0),
            Label(credits.label).css("figure-14").xalign(0),
        ])
        .hexpand()
        .align(horizontal: .fill)
    }
}
