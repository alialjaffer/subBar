import AppKit
import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct LimitStrip: View {
    private static let rowHeight: CGFloat = 78
    private static let mostPerRow = 5
    private static let mostRows = 2

    let subscriptions: [Subscription]
    let focus: LimitFocus
    let onEdit: (Subscription) -> Void

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Self.rows(of: subscriptions), id: \.first?.id) { plans in
                        LimitRow(
                            plans: plans, openPlan: subscriptions.count == 1 ? subscriptions[0].id : focus.plan,
                            latestPlan: focus.latest, now: timeline.date, onPointer: focus.pointerMoved, onEdit: onEdit)
                            .frame(height: Self.rowHeight, alignment: .bottom)
                    }
                }
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            .scrollDisabled(Self.rowCount(for: subscriptions.count) <= Self.mostRows)
            .frame(height: Self.height(for: subscriptions.count))
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            focus.pointerMoved(to: nil)
        }
    }

    static func height(for count: Int) -> CGFloat {
        let rows = rowCount(for: count)
        return rows > mostRows ? (CGFloat(mostRows) + 0.4) * rowHeight : CGFloat(rows) * rowHeight
    }

    static func rows<Item>(of items: [Item]) -> [[Item]] {
        guard !items.isEmpty else { return [] }
        let rowCount = rowCount(for: items.count)
        let perRow = (items.count + rowCount - 1) / rowCount
        return stride(from: 0, to: items.count, by: perRow).map { Array(items[$0..<min($0 + perRow, items.count)]) }
    }

    private static func rowCount(for count: Int) -> Int {
        (count + mostPerRow - 1) / mostPerRow
    }
}

private struct LimitRow: View {
    private static let width = Metrics.panelSize.width - 2 * Metrics.margin
    private static let cardHeight: CGFloat = 70
    private static let dialSize: CGFloat = 53
    private static let dock = CGPoint(x: 10 + Self.dialSize / 2, y: cardHeight / 2)

    let plans: [Subscription]
    let openPlan: Subscription.ID?
    let latestPlan: Subscription.ID?
    let now: Date
    let onPointer: (Subscription.ID?) -> Void
    let onEdit: (Subscription) -> Void

    @Environment(UsageMonitor.self) private var usage
    @Environment(ResetReminders.self) private var reminders
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.palette) private var palette

    var body: some View {
        let open = plans.firstIndex { $0.id == openPlan }
        ZStack(alignment: .topLeading) {
            card(isOpen: open != nil, slot: open ?? plans.firstIndex { $0.id == latestPlan } ?? 0)
            ForEach(Array(plans.enumerated()), id: \.element.id) { slot, plan in
                item(plan, at: slot, open: open)
            }
        }
        .frame(width: Self.width, height: Self.cardHeight + 4, alignment: .topLeading)
        .contentShape(.rect)
        .onContinuousHover { phase in
            switch phase {
            case .active(let point): onPointer(plan(at: point).id)
            case .ended: onPointer(nil)
            }
        }
        .gesture(SpatialTapGesture().onEnded { onEdit(plan(at: $0.location)) })
    }

    private func card(isOpen: Bool, slot: Int) -> some View {
        let isSmall = !isOpen && !reduceMotion
        return ZStack {
            palette.shape(14).fill(palette.control)
                .scaleEffect(isSmall ? 0.25 : 1, anchor: UnitPoint(x: slotCenter(slot) / Self.width, y: 0.5))
            LimitDetails(plan: plans[slot], reading: reading(for: plans[slot]), now: now, isOpen: isOpen)
                .animation(reduceMotion ? nil : Motion.quick, value: slot)
                .padding(.leading, Self.dock.x + Self.dialSize / 2 + 12)
                .padding(.trailing, 14)
                .offset(x: isSmall ? 14 : 0)
                .opacity(isOpen ? 1 : 0)
                .animation(isOpen ? Motion.fan.delay(0.08) : .easeOut(duration: 0.1), value: isOpen)
        }
        .frame(width: Self.width, height: Self.cardHeight)
        .opacity(isOpen ? 1 : 0)
        .animation(reduceMotion ? Motion.fade : Motion.fan, value: isOpen)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func item(_ plan: Subscription, at slot: Int, open: Int?) -> some View {
        let isShown = open == nil || open == slot
        let center = open == nil ? CGPoint(x: slotCenter(slot), y: Self.dialSize / 2) : Self.dock
        LimitDial(
            plan: plan, report: report(for: plan), now: now, turns: open == nil || reduceMotion ? 0 : -1,
            size: Self.dialSize) { SubscriptionIcon(plan, size: $0, isRound: true, showsBadge: false) }
            .scaleEffect(isShown || reduceMotion ? 1 : 0.7)
            .position(center)
            .animation(reduceMotion ? nil : Motion.fan, value: open == nil)
            .opacity(isShown ? 1 : 0)
            .animation(Motion.fade, value: open)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(plan.name)
            .accessibilityValue(spokenReading(for: plan))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onEdit(plan) }
            .accessibilityActions {
                ForEach(blockedLimits(of: plan)) { limits in
                    Button("\(limits.name ?? plan.name): \(reminders.hint(for: limits, of: plan))") {
                        Task { await reminders.toggle(limits, of: plan) }
                    }
                }
            }
        caption(for: plan)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: Self.width / CGFloat(plans.count) - 4)
            .position(x: slotCenter(slot), y: Self.dialSize + 10)
            .opacity(open == nil ? 1 : 0)
            .animation(Motion.fade, value: open == nil)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func caption(for plan: Subscription) -> some View {
        switch reading(for: plan) {
        case .report(let report):
            LimitCaption(plan: plan, report: report, now: now, format: currency.format)
        case .problem:
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 10))
                .foregroundStyle(palette.warning)
        case nil:
            Text("…").themedText(size: 11).foregroundStyle(palette.mutedText)
        }
    }

    private func slotCenter(_ slot: Int) -> CGFloat {
        Self.width / CGFloat(plans.count) * (CGFloat(slot) + 0.5)
    }

    private func plan(at point: CGPoint) -> Subscription {
        let slot = Int(point.x / Self.width * CGFloat(plans.count))
        return plans[min(max(slot, 0), plans.count - 1)]
    }

    private func reading(for plan: Subscription) -> UsageMonitor.Reading? {
        plan.usageAccount.flatMap { usage.readings[$0] }
    }

    private func report(for plan: Subscription) -> UsageReport? {
        guard case .report(let report) = reading(for: plan) else { return nil }
        return report
    }

    private func blockedLimits(of plan: Subscription) -> [ShownLimits] {
        (report(for: plan).map(plan.limits) ?? []).filter { $0.report.blockingMeter(at: now) != nil }
    }

    private func spokenReading(for plan: Subscription) -> String {
        switch reading(for: plan) {
        case .report(let report): return plan.spokenLimits(in: report, at: now, format: currency.format)
        case .problem(let message): return message
        case nil: return "Loading"
        }
    }
}
