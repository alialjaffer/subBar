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

private struct WarningField: View {
    private static let settings = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!

    @Binding var amount: Decimal?

    @Environment(LowBalanceAlerts.self) private var alerts
    @Environment(\.openURL) private var openURL
    @Environment(\.palette) private var palette

    var body: some View {
        LabeledContent("Warn me when the balance is below") {
            TextField("Lowest balance", value: $amount, format: .number, prompt: Text("No warning"))
                .themedField()
        }
        .task { await alerts.updatePermission() }
        if amount != nil {
            switch alerts.isAllowed {
            case false?:
                FieldNote("Notifications are off for Subbar.", color: palette.critical)
                Button("Open System Settings") { openURL(Self.settings) }.buttonStyle(PillButtonStyle())
            case nil: FieldNote("When you save, macOS asks if Subbar can send notifications.")
            case true?: EmptyView()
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
            if account.provider.profile.access == .apiKey {
                WarningField(amount: $draft.warnBelow)
            } else {
                LabeledContent("Clock around the icon") {
                    SegmentedChoice(options: LimitClock.allCases.map { ($0, $0.label) }, selection: $draft.clock)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                ToggleRow(
                    label: "Recurring payment", isOn: Binding { draft.hasCharges } set: { draft.setHasCharges($0) })
                FieldNote("Turn this off for top-up credits and free plans.")
            }
        }
    }
}
