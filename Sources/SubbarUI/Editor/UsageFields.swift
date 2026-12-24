import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct ServicePicker: View {
    @Binding var draft: SubscriptionDraft

    var body: some View {
        LabeledContent("Service") {
            ChipFlow {
                ForEach(UsageProvider.allCases, id: \.self) { provider in
                    Chip(label: provider.profile.label, isSelected: draft.usage == provider) { draft.choose(provider) }
                }
            }
        }
    }
}

struct UsageFields: View {
    @Binding var draft: SubscriptionDraft
    let savedProvider: UsageProvider?

    var body: some View {
        if let account = draft.usageAccount {
            UsageAccountFields(
                account: account, isNew: account.provider != savedProvider,
                location: $draft.toolLocation, signIn: $draft.signIn, apiKey: $draft.apiKey)
            if account.provider.profile.access != .apiKey {
                LabeledContent("Clock around the icon") {
                    SegmentedChoice(options: LimitClock.allCases.map { ($0, $0.label) }, selection: $draft.clock)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                ToggleRow(
                    label: "Regular payment", isOn: Binding { draft.hasCharges } set: { draft.setHasCharges($0) })
                FieldNote("Turn this off for top-up credits and free plans.")
            }
        }
    }
}
