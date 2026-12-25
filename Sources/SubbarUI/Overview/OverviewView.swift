import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct OverviewView: View {
    let store: SubscriptionStore
    let model: OverviewModel
    let navigate: (PanelModel.Screen) -> Void
    let onToggle: (PanelModel.SidePanel) -> Void

    @Environment(CurrencyModel.self) private var currency
    @Environment(UpdateModel.self) private var updates
    @Environment(\.palette) private var palette
    @AppStorage(PreferenceKey.showsUpcoming) private var showsUpcoming = PreferenceDefault.showsUpcoming

    var body: some View {
        let charges = store.subscriptions.charges(in: model.month)
        let tracked = store.trackedSubscriptions

        VStack(spacing: 0) {
            HeaderBar {
                IconButton(label: "Add subscription", systemImage: "plus") { navigate(.adding(model.today)) }
                IconButton(label: "Themes", systemImage: "paintpalette", action: { onToggle(.themes) })
            } trailing: {
                IconButton(label: "Statistics", systemImage: "chart.bar.xaxis") { navigate(.statistics) }
                IconButton(label: "All subscriptions", systemImage: "list.bullet") { navigate(.all) }
                IconButton(
                    label: updates.isAvailable ? "Settings, update available" : "Settings", systemImage: "gearshape"
                ) { onToggle(.settings) }
                    .overlay(alignment: .topTrailing) {
                        if updates.isAvailable {
                            Circle().fill(palette.critical).frame(width: 7, height: 7).padding(3).allowsHitTesting(false)
                        }
                    }
            }
            MonthBalanceText(
                MonthBalance(charges, in: model.month, today: model.today, using: currency.converter),
                format: currency.format, currency: currency.main, size: 42)
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 16)
            CalendarCard(
                model: model, charges: charges,
                onEdit: { navigate(.editor($0)) },
                onTogglePaid: { store.togglePaid($0, today: model.today) },
                onAdd: { navigate(.adding($0)) },
                onDrop: { model.proposeMove(of: $0, to: $1, in: store.subscriptions) })
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 22)
            if !tracked.isEmpty {
                UsageSection(subscriptions: tracked) { navigate(.editor($0)) }
                    .padding(.top, 24)
            }
            if store.subscriptions.isEmpty {
                EmptyLibrary(
                    onAdd: { navigate(.adding(model.today)) },
                    onAddExamples: { store.addExamples(in: model.today.calendarMonth) })
            } else {
                if showsUpcoming {
                    let listed = model.listedCharges(from: charges, using: currency.converter)
                    ChargeList(
                        model: model, charges: listed, onEdit: { navigate(.editor($0)) },
                        onTogglePaid: { store.togglePaid($0, today: model.today) })
                        .padding(.top, tracked.isEmpty ? 26 : 12)
                }
                if store.hasExamples {
                    Button("Remove examples") { store.removeExamples() }
                        .buttonStyle(PillButtonStyle())
                        .padding(.vertical, 14)
                }
            }
        }
        .padding(.bottom, showsUpcoming || store.hasExamples ? 0 : 24)
        .overlayPreferenceValue(DayCardAnchorKey.self) { anchors in
            GeometryReader { proxy in dayCard(anchors, in: proxy, charges: charges) }
        }
        .animation(Motion.quick, value: model.selectedDay)
        .overlay {
            if let move = model.pendingMove {
                MoveConfirmation(
                    move: move,
                    onConfirm: {
                        store.save(move.result, editedFrom: move.subscription)
                        model.finishMove()
                    },
                    onCancel: { model.finishMove() })
                    .transition(.opacity)
            }
        }
        .animation(.snappy(duration: 0.2), value: model.pendingMove)
    }
}

extension OverviewView {
    @ViewBuilder
    private func dayCard(_ anchors: DayCardAnchors, in proxy: GeometryProxy, charges: [Charge]) -> some View {
        let listed = model.chargesOnSelectedDay(from: charges)
        if let day = model.selectedDay, let cell = anchors.day, let calendar = anchors.calendar, !listed.isEmpty {
            let bounds = proxy[cell]
            DayCard(
                day: day, charges: listed, today: model.today,
                layout: DayCardLayout(
                    day: CGPoint(x: bounds.midX, y: bounds.midY), calendar: proxy[calendar],
                    height: proxy.size.height, count: listed.count),
                onEdit: { navigate(.editor($0)) },
                onTogglePaid: { store.togglePaid($0, today: model.today) },
                onClose: { model.clearSelection() })
                .transition(
                    .scale(
                        scale: 0.6,
                        anchor: UnitPoint(x: bounds.midX / proxy.size.width, y: bounds.midY / proxy.size.height))
                    .combined(with: .opacity))
        }
    }
}

private struct EmptyLibrary: View {
    let onAdd: () -> Void
    let onAddExamples: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("No subscriptions yet").themedText(size: 14, weight: .semibold)
            HStack {
                Button("Add subscription", action: onAdd).buttonStyle(PrimaryButtonStyle())
                Button("Load examples", action: onAddExamples).buttonStyle(SecondaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, minHeight: 130, maxHeight: .infinity)
    }
}
