import SubbarCore
import SubbarDesign
import SwiftUI

struct OverviewView: View {
    let store: SubscriptionStore
    let model: OverviewModel
    let navigate: (PanelView.Screen) -> Void
    let onToggleThemes: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette
    @AppStorage(PreferenceKey.showsUpcoming) private var showsUpcoming = PreferenceDefault.showsUpcoming

    var body: some View {
        let charges = store.subscriptions.charges(in: model.month)
        let tracked = store.trackedSubscriptions

        VStack(spacing: 0) {
            HeaderBar(title: "Subscriptions") {
                IconButton(label: "Add subscription", systemImage: "plus") { navigate(.adding(model.today)) }
                IconButton(label: "Themes", systemImage: "paintpalette", action: onToggleThemes)
            } trailing: {
                IconButton(label: "All subscriptions", systemImage: "list.bullet") { navigate(.all) }
                IconButton(label: "Settings", systemImage: "gearshape") { navigate(.settings) }
            }
            MonthTotal(month: model.month, total: charges.total(using: currency.converter))
                .padding(.top, 16)
            CalendarCard(
                model: model, charges: charges,
                onEdit: { navigate(.editor($0)) },
                onAdd: { navigate(.adding($0)) },
                onDrop: { model.proposeMove(of: $0, to: $1, in: store.subscriptions) })
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 22)
                .background(alignment: .topTrailing) {
                    if palette.hasSunset {
                        Sun()
                            .frame(width: 132, height: 132)
                            .offset(x: -38, y: sunHeight)
                            .animation(.spring(duration: 0.6, bounce: 0.15), value: model.month)
                    }
                }
            if !tracked.isEmpty {
                UsageSection(subscriptions: tracked) { navigate(.editor($0)) }
                    .padding(.top, 24)
            }
            if store.subscriptions.isEmpty {
                EmptyLibrary(
                    onAdd: { navigate(.adding(model.today)) },
                    onAddExamples: { store.addExamples(in: model.today.calendarMonth) })
            } else {
                if showsUpcoming || model.selectedDay != nil {
                    let listed = model.listedCharges(from: charges, using: currency.converter)
                    ChargeList(model: model, charges: listed) { navigate(.editor($0)) }
                        .frame(height: showsUpcoming ? nil : ChargeList.compactHeight(for: listed.count))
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
        .overlay {
            if let move = model.pendingMove {
                MoveConfirmation(
                    move: move,
                    onConfirm: {
                        store.save(move.result)
                        model.finishMove()
                    },
                    onCancel: { model.finishMove() })
                    .transition(.opacity)
            }
        }
        .animation(.snappy(duration: 0.2), value: model.pendingMove)
    }

    private var sunHeight: CGFloat {
        let elapsed = model.month.progress(on: model.today)
        return -98 + 86 * elapsed
    }
}

private struct MonthTotal: View {
    let month: CalendarMonth
    let total: ChargeTotal

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: palette.hasSunset ? .leading : .center, spacing: 2) {
            Text(currency.format.string(total.amount, in: currency.main))
                .headline(size: palette.hasSunset ? 36 : 42)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText(value: NSDecimalNumber(decimal: total.amount).doubleValue))
                .animation(.snappy, value: total)
            Text(caption)
                .themedLabel(size: 13)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(palette.secondaryText)
        }
        .frame(maxWidth: palette.hasSunset ? 206 : nil, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: palette.hasSunset ? .leading : .center)
        .padding(.horizontal, Metrics.margin)
        .accessibilityElement(children: .combine)
    }

    private var caption: String {
        let due = "Due in \(month.name)"
        guard total.unconvertedCount > 0 else { return due }
        return "\(due), without \(total.unconvertedCount) in other currencies"
    }
}

private struct EmptyLibrary: View {
    let onAdd: () -> Void
    let onAddExamples: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("No subscriptions yet").font(.system(size: 14, weight: .semibold))
            HStack {
                Button("Add subscription", action: onAdd).buttonStyle(PrimaryButtonStyle())
                Button("Load examples", action: onAddExamples).buttonStyle(SecondaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, minHeight: 130, maxHeight: .infinity)
    }
}
