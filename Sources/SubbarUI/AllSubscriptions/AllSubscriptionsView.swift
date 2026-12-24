import SubbarCore
import SubbarDesign
import SwiftUI

struct AllSubscriptionsView: View {
    let subscriptions: [Subscription]
    let onEdit: (Subscription) -> Void
    let onAdd: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HeaderBar(title: "All subscriptions") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                IconButton(label: "Add subscription", systemImage: "plus", action: onAdd)
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(sorted) { subscription in
                        SubscriptionRow(subscription: subscription, detail: detail(for: subscription))
                            .onTapGesture { onEdit(subscription) }
                            .accessibilityElement(children: .combine)
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { onEdit(subscription) }
                    }
                }
                .padding(.horizontal, Layout.margin - 8)
            }
            .scrollIndicators(.never)
        }
        .onExitCommand(perform: onClose)
    }

    private var sorted: [Subscription] {
        subscriptions.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func detail(for subscription: Subscription) -> String {
        guard let endDate = subscription.endDate else {
            return "\(subscription.cycle.label), since \(subscription.firstCharge.mediumLabel)"
        }
        return "\(subscription.cycle.label), until \(endDate.mediumLabel)"
    }
}
