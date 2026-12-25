import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

enum LimitStripMetrics {
    static let rowHeight = 78
    static let cardHeight = 70
    static let mostPerRow = 5
    static let mostRows = 2
    static let dialSize = LimitDialMetrics.defaultSize
    static let width = PanelMetrics.width - 2 * 22

    static func rowCount(for count: Int) -> Int {
        guard count > 0 else { return 0 }
        return (count + mostPerRow - 1) / mostPerRow
    }

    static func height(for count: Int) -> Int {
        let rows = rowCount(for: count)
        return rows > mostRows ? mostRows * rowHeight + rowHeight * 2 / 5 : rows * rowHeight
    }

    static func rows<Item>(of items: [Item]) -> [[Item]] {
        guard !items.isEmpty else { return [] }
        let count = rowCount(for: items.count)
        let perRow = (items.count + count - 1) / count
        return stride(from: 0, to: items.count, by: perRow).map {
            Array(items[$0..<min($0 + perRow, items.count)])
        }
    }
}

@MainActor
final class LimitStrip: Box {
    private let subscriptions: [Subscription]
    private let context: AppContext
    private let now: Date
    private let palette: LinuxPalette?
    private let onSelect: @MainActor (Subscription.ID?) -> Void
    private let onEdit: @MainActor (Subscription) -> Void
    private var rowEntries: [RowEntry] = []
    private var renderedOpenPlan: Subscription.ID?

    private struct RowEntry {
        let plans: [Subscription]
        let container: Box
        var displayedPlan: Subscription.ID?
    }

    init(
        subscriptions: [Subscription],
        context: AppContext,
        now: Date,
        palette: LinuxPalette?,
        openPlan: Subscription.ID?,
        onSelect: @escaping @MainActor (Subscription.ID?) -> Void,
        onEdit: @escaping @MainActor (Subscription) -> Void
    ) {
        self.subscriptions = subscriptions
        self.context = context
        self.now = now
        self.palette = palette
        self.onSelect = onSelect
        self.onEdit = onEdit
        super.init(.vertical, spacing: 0)

        let effectiveOpen = effectiveOpenPlanID(openPlan)
        renderedOpenPlan = effectiveOpen
        for plans in LimitStripMetrics.rows(of: subscriptions) {
            let container = Box(.vertical, spacing: 0)
                .sizeRequest(width: LimitStripMetrics.width, height: LimitStripMetrics.rowHeight)
            let active = plans.first { $0.id == effectiveOpen }
            container.append(buildRowContent(plans: plans, active: active))
            if subscriptions.count > 1 {
                container.onHover { [weak self] inside in
                    guard let self, !inside else { return }
                    self.onSelect(nil)
                }
            }
            rowEntries.append(RowEntry(plans: plans, container: container, displayedPlan: active?.id))
            append(container)
        }
    }

    func update(openPlan: Subscription.ID?) {
        let effectiveOpen = effectiveOpenPlanID(openPlan)
        guard effectiveOpen != renderedOpenPlan else { return }
        renderedOpenPlan = effectiveOpen
        for index in rowEntries.indices {
            let plans = rowEntries[index].plans
            let active = plans.first { $0.id == effectiveOpen }
            guard active?.id != rowEntries[index].displayedPlan else { continue }
            rowEntries[index].displayedPlan = active?.id
            let container = rowEntries[index].container
            container.removeAll()
            container.append(buildRowContent(plans: plans, active: active))
        }
    }

    private func effectiveOpenPlanID(_ openPlan: Subscription.ID?) -> Subscription.ID? {
        if subscriptions.count == 1 {
            return subscriptions[0].id
        }
        return openPlan
    }

    private func buildRowContent(plans: [Subscription], active: Subscription?) -> Widget {
        let widget: Widget
        if let active {
            widget = buildOpenCard(for: active)
        } else {
            widget = buildDialRow(plans: plans)
        }
        return widget
            .sizeRequest(height: LimitStripMetrics.cardHeight)
            .align(horizontal: .fill, vertical: .end)
            .vexpand()
    }

    private func buildOpenCard(for plan: Subscription) -> Widget {
        let reading = reading(for: plan)
        let report = report(for: reading)
        let spoken = limitSpokenReading(for: reading, now: now, format: context.currency.format)
        let radius = palette?.corner(14) ?? 14
        let fill = palette?.control.rgba() ?? RGBA(hex: 0x2C2C2E)
        let background = Canvas { cr, width, height in
            cr.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: radius)
            cr.fill(color: fill)
        }
        .sizeRequest(height: LimitStripMetrics.cardHeight)
        .hexpand()

        let dial = limitDial(
            plan: plan,
            report: report,
            now: now,
            palette: palette,
            context: context,
            size: LimitStripMetrics.dialSize,
            turns: -1
        )
        let dialButton = Button(child: dial) { [weak self] in
            self?.onEdit(plan)
        }
        .css("button-plain")
        .accessibleLabel("\(plan.name). \(spoken)")
        .tooltip(spoken)
        .align(horizontal: .start, vertical: .center)

        let details = limitDetails(
            reading: reading,
            now: now,
            currency: context.currency,
            palette: palette
        )

        let content = Box(.horizontal, spacing: 12, children: [dialButton, details])
            .margin(top: 0, leading: 10, bottom: 0, trailing: 14)
            .align(horizontal: .fill, vertical: .center)
            .sizeRequest(height: LimitStripMetrics.cardHeight)

        return Overlay(child: background, overlays: [content])
            .sizeRequest(height: LimitStripMetrics.cardHeight)
            .hexpand()
    }

    private func buildDialRow(plans: [Subscription]) -> Widget {
        let row = Box(.horizontal, spacing: 0).homogeneous().hexpand()
        for plan in plans {
            row.append(buildDialItem(plan))
        }
        return row
    }

    private func buildDialItem(_ plan: Subscription) -> Widget {
        let reading = reading(for: plan)
        let report = report(for: reading)
        let spoken = limitSpokenReading(for: reading, now: now, format: context.currency.format)
        let dial = limitDial(
            plan: plan,
            report: report,
            now: now,
            palette: palette,
            context: context,
            size: LimitStripMetrics.dialSize
        )
        .align(horizontal: .center)

        let caption = buildCaption(for: plan, reading: reading)
        let column = Box(.vertical, spacing: 2, children: [dial, caption])
            .align(horizontal: .center, vertical: .center)

        let button = Button(child: column) { [weak self] in
            self?.onEdit(plan)
        }
        .css("button-plain")
        .accessibleLabel("\(plan.name). \(spoken)")
        .tooltip(spoken)
        .hexpand()

        if subscriptions.count > 1 {
            button.onHover { [weak self] inside in
                guard let self, inside else { return }
                self.onSelect(plan.id)
            }
        }
        return button
    }

    private func buildCaption(for plan: Subscription, reading: UsageMonitor.Reading?) -> Widget {
        switch reading {
        case .report(let report):
            return limitCaption(plan: plan, report: report, now: now, format: context.currency.format)
        case .problem:
            return Icon("dialog-warning-symbolic", pixelSize: 10)
                .css("warning-text")
                .align(horizontal: .center)
        case nil:
            return Label("…")
                .css("text-11", "muted")
                .align(horizontal: .center)
        }
    }

    private func reading(for plan: Subscription) -> UsageMonitor.Reading? {
        plan.usageAccount.flatMap { context.usage.readings[$0] }
    }

    private func report(for reading: UsageMonitor.Reading?) -> UsageReport? {
        guard case .report(let report) = reading else { return nil }
        return report
    }
}
