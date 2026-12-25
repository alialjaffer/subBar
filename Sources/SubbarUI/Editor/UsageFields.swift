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

    private static let shares: [(value: Decimal?, label: String)] = [(nil, "Off"), (10, "10%"), (25, "25%"), (50, "50%")]

    let isBalance: Bool
    @Binding var amount: Decimal?

    @Environment(LowLimitAlerts.self) private var alerts
    @Environment(\.openURL) private var openURL
    @Environment(\.palette) private var palette

    var body: some View {
        LabeledContent(isBalance ? "Warn me when the balance is below" : "Warn me when a limit is below") {
            if isBalance {
                TextField("Lowest balance", value: $amount, format: .number, prompt: Text("No warning"))
                    .themedField()
            } else {
                SegmentedChoice(options: Self.shares, selection: $amount)
            }
        }
        .task { await alerts.updatePermission() }
        if amount != nil {
            switch alerts.isAllowed {
            case false?:
                FieldNote("Notifications are off for subBar.", color: palette.critical)
                Button("Open System Settings") { openURL(Self.settings) }.buttonStyle(PillButtonStyle())
            case nil: FieldNote("When you save, macOS asks if subBar can send notifications.")
            case true?: EmptyView()
            }
        }
    }
}

private struct LimitGroupField: View {
    let account: UsageAccount
    @Binding var draft: SubscriptionDraft

    @Environment(UsageMonitor.self) private var usage

    var body: some View {
        if let groups = usage.groups(of: account) {
            let shown = draft.shownGroups(of: groups)
            LabeledContent("Limits to show") {
                ChipFlow {
                    ForEach(groups) { group in
                        Chip(label: group.name, isSelected: shown.contains(group.id)) {
                            draft.toggleGroup(group.id, of: groups)
                        }
                    }
                }
            }
            if groups.count > LimitGroup.mostShown {
                FieldNote("Two at most. Add another subscription to see more.")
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
            LimitGroupField(account: account, draft: $draft)
            WarningField(isBalance: account.provider.profile.access == .apiKey, amount: $draft.warnBelow)
            VStack(alignment: .leading, spacing: 4) {
                ToggleRow(
                    label: "Recurring payment", isOn: Binding { draft.hasCharges } set: { draft.setHasCharges($0) })
                FieldNote("Turn this off for top-up credits and free plans.")
            }
        }
    }
}
