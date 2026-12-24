import SubbarCore
import SubbarDesign
import SwiftUI

struct EditorView: View {
    let subscription: Subscription?
    let onSave: (Subscription, String?) -> Void
    let onDelete: (Subscription.ID) -> Void
    let onClose: () -> Void

    @State private var draft: SubscriptionDraft
    @State private var search = AppSearch()
    @State private var iconQuery = ""
    @State private var isConfirmingDelete = false
    @Environment(IconLibrary.self) private var icons
    @FocusState private var isNameFocused: Bool

    init(
        subscription: Subscription?,
        today: CalendarDay,
        mainCurrency: String,
        onSave: @escaping (Subscription, String?) -> Void,
        onDelete: @escaping (Subscription.ID) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.subscription = subscription
        self.onSave = onSave
        self.onDelete = onDelete
        self.onClose = onClose
        _draft = State(
            initialValue: SubscriptionDraft(subscription, today: today, mainCurrency: mainCurrency))
    }

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: subscription == nil ? "New subscription" : "Edit subscription") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                EmptyView()
            }
            icon
                .modifier(BadgeOverlay(text: draft.badge, iconSize: 56))
                .padding(.vertical, 12)
            fields
            AppPicker(search: search, query: $iconQuery, selection: draft.appID) { draft.choose($0) }
                .padding(.top, 12)
            actions
        }
        .task(id: searchTerm) {
            await search.update(for: searchTerm, in: icons.catalog)
            if iconQuery.isEmpty { draft.suggest(from: search.results) }
        }
        .onChange(of: draft.name) { draft.suggestUsage() }
        .onAppear { isNameFocused = subscription == nil }
        .onExitCommand(perform: onClose)
    }

    private var searchTerm: String {
        iconQuery.isEmpty ? draft.name : iconQuery
    }

    @ViewBuilder
    private var icon: some View {
        if let listing = draft.listing {
            ListingIcon(listing: listing, size: 56)
        } else {
            SubscriptionIcon(name: draft.name, appID: draft.appID, size: 56)
        }
    }

    private var fields: some View {
        VStack(spacing: 8) {
            LabeledContent("Name") {
                HStack(spacing: 6) {
                    TextField("Name", text: $draft.name, prompt: Text("Spotify"))
                        .themedField()
                        .focused($isNameFocused)
                    TextField("Label", text: $draft.badge, prompt: Text("Label"))
                        .themedField()
                        .frame(width: 56)
                        .help("Up to \(Subscription.badgeLimit) characters, shown on the icon")
                }
            }
            LabeledContent("Price") {
                HStack(spacing: 6) {
                    TextField("Price", value: $draft.price, format: .number, prompt: Text("0.00"))
                        .themedField()
                    CurrencyPicker(selection: $draft.currency, tag: { $0 }) { EmptyView() }
                        .frame(width: 96)
                }
            }
            LabeledContent("Repeats") {
                Picker("Repeats", selection: $draft.cycle) {
                    ForEach(BillingCycle.allCases, id: \.self) { Text($0.label).tag($0) }
                }
            }
            LabeledContent("First charge") {
                DatePicker("First charge", selection: $draft.firstCharge, displayedComponents: .date)
            }
            LabeledContent("End date?") {
                HStack {
                    Toggle("End date", isOn: $draft.hasEndDate).toggleStyle(.checkbox)
                    if draft.hasEndDate {
                        DatePicker(
                            "End date", selection: $draft.endDate, in: draft.firstCharge...,
                            displayedComponents: .date)
                    }
                }
                .frame(height: 22)
            }
            LabeledContent("AI limits") {
                Picker("AI limits", selection: usageBinding) {
                    Text("None").tag(UsageProvider?.none)
                    ForEach(UsageProvider.allCases, id: \.self) { Text($0.profile.label).tag(Optional($0)) }
                }
            }
            if let account = draft.usageAccount {
                UsageAccountFields(
                    account: account, isNew: account.provider != subscription?.usage,
                    location: $draft.toolLocation, apiKey: $draft.apiKey)
            }
        }
        .environment(\.calendar, Calendar(identifier: .gregorian))
        .labeledContentStyle(FieldRowStyle())
        .padding(.horizontal, Layout.margin)
    }

    private var usageBinding: Binding<UsageProvider?> {
        Binding { draft.usage } set: { draft.choose($0) }
    }

    private var actions: some View {
        HStack {
            if let subscription {
                Button(isConfirmingDelete ? "Click again to delete" : "Delete", role: .destructive) {
                    if isConfirmingDelete { onDelete(subscription.id) }
                    isConfirmingDelete = true
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            Spacer()
            Button("Save") {
                if let result = draft.subscription { onSave(result, draft.newAPIKey) }
            }
            .buttonStyle(PrimaryButtonStyle())
            .keyboardShortcut(.defaultAction)
            .disabled(draft.subscription == nil)
        }
        .padding(.horizontal, Layout.margin)
        .padding(.vertical, 14)
    }
}
