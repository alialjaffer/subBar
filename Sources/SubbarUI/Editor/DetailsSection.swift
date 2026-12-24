import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct DetailsSection: View {
    @Binding var draft: SubscriptionDraft
    let savedProvider: UsageProvider?

    @State private var search = AppSearch()
    @State private var iconQuery = ""
    @Environment(IconLibrary.self) private var icons

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LabeledContent("Category") {
                ChipFlow {
                    ForEach(SubscriptionCategory.allCases, id: \.self) { category in
                        Chip(label: category.label, isSelected: draft.category == category) { draft.choose(category) }
                    }
                }
            }
            LabeledContent("AI limits") {
                ChipFlow {
                    Chip(label: "None", isSelected: draft.usage == nil) { draft.choose(UsageProvider?.none) }
                    ForEach(UsageProvider.allCases, id: \.self) { provider in
                        Chip(label: provider.profile.label, isSelected: draft.usage == provider) {
                            draft.choose(provider)
                        }
                    }
                }
            }
            if let account = draft.usageAccount {
                UsageAccountFields(
                    account: account, isNew: account.provider != savedProvider,
                    location: $draft.toolLocation, signIn: $draft.signIn, apiKey: $draft.apiKey)
            }
            if let usage = draft.usage, usage.profile.access != .apiKey {
                LabeledContent("Clock around the icon") {
                    SegmentedChoice(options: LimitClock.allCases.map { ($0, $0.label) }, selection: $draft.clock)
                }
            }
            LabeledContent("Label on the icon") {
                TextField("Label", text: $draft.badge, prompt: Text("WRK")).themedField().frame(width: 72)
            }
            LabeledContent("Icon from another app") {
                HStack {
                    TextField("Icon search", text: $iconQuery, prompt: Text("Search the App Store")).themedField()
                    if draft.appID != nil {
                        Button("No icon") { draft.choose(AppListing?.none) }.buttonStyle(PillButtonStyle())
                    }
                }
            }
            if !iconQuery.isEmpty {
                AppStrip(listings: search.results, selection: draft.appID) { draft.choose($0) }
                    .padding(.horizontal, -Metrics.margin)
            }
        }
        .animation(Motion.quick, value: draft.usage)
        .animation(Motion.quick, value: iconQuery.isEmpty)
        .task(id: iconQuery) { await search.update(for: iconQuery, in: icons.catalog) }
    }
}
