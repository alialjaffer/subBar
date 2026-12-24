import AppKit
import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct LimitStrip: View {
    private static let rowHeight: CGFloat = 78
    private static let mostPerRow = 5

    let subscriptions: [Subscription]
    let focus: LimitFocus
    let onEdit: (Subscription) -> Void

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            VStack(spacing: 0) {
                ForEach(Self.rows(of: subscriptions), id: \.first?.id) { plans in
                    LimitRow(
                        plans: plans, openPlan: subscriptions.count == 1 ? subscriptions[0].id : focus.plan,
                        latestPlan: focus.latest, now: timeline.date, onPointer: focus.pointerMoved, onEdit: onEdit)
                        .frame(height: Self.rowHeight, alignment: .bottom)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            focus.pointerMoved(to: nil)
        }
    }

    static func height(for count: Int) -> CGFloat {
        CGFloat(rowCount(for: count)) * rowHeight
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
    private static let dock = CGPoint(x: 10 + LimitDial.size / 2, y: cardHeight / 2)

    let plans: [Subscription]
    let openPlan: Subscription.ID?
    let latestPlan: Subscription.ID?
    let now: Date
    let onPointer: (Subscription.ID?) -> Void
    let onEdit: (Subscription) -> Void

    @Environment(UsageMonitor.self) private var usage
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
            LimitDetails(reading: reading(for: plans[slot]), now: now, isOpen: isOpen)
                .animation(reduceMotion ? nil : Motion.quick, value: slot)
                .padding(.leading, Self.dock.x + LimitDial.size / 2 + 12)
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
        let center = open == nil ? CGPoint(x: slotCenter(slot), y: LimitDial.size / 2) : Self.dock
        LimitDial(
            subscription: plan, timeLeft: report(for: plan)?.timeLeft(on: plan.clock, at: now),
            turns: open == nil || reduceMotion ? 0 : -1,
            blockedFor: report(for: plan)?.blockingMeter(at: now)?.timeLeftLabel(at: now),
            isLow: report(for: plan).map(plan.hasLowBalance) ?? false)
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
        caption(for: plan)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: Self.width / CGFloat(plans.count) - 4)
            .position(x: slotCenter(slot), y: LimitDial.size + 10)
            .opacity(open == nil ? 1 : 0)
            .animation(Motion.fade, value: open == nil)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func caption(for plan: Subscription) -> some View {
        switch reading(for: plan) {
        case .report(let report):
            if let balance = report.balance {
                Text(currency.format.string(balance.amount, in: balance.currency))
                    .themedFigure(size: 11)
                    .foregroundStyle(
                        balance.amount <= 0 ? palette.criticalText : plan.hasLowBalance(report) ? palette.warningText : palette.text)
            } else if let credits = report.creditsInUse(at: now) {
                Text("\(credits.label) cr").themedFigure(size: 11).foregroundStyle(palette.text)
            } else if let meter = report.lowestMeter(at: now) {
                HStack(spacing: 3) {
                    Text(meter.window.shortLabel).themedText(size: 10.5).foregroundStyle(palette.mutedText)
                    Text(meter.remainingLabel)
                        .themedFigure(size: 11)
                        .foregroundStyle(palette.meterText(meter.remainingPercent))
                }
            }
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

    private func spokenReading(for plan: Subscription) -> String {
        switch reading(for: plan) {
        case .report(let report):
            let balance = report.balance.map { "Balance \(currency.format.string($0.amount, in: $0.currency))" }
            let meters = report.meters.map { meter in
                let reset = meter.timeLeftLabel(at: now).map { ", resets in \($0)" } ?? ""
                return "\(meter.window.label) \(meter.remainingLabel) remaining\(reset)"
            }
            let credits = report.credits.map { "Credits \($0.label)" }
            return ([balance].compactMap { $0 } + meters + [credits].compactMap { $0 }).joined(separator: ". ")
        case .problem(let message): return message
        case nil: return "Loading"
        }
    }
}
