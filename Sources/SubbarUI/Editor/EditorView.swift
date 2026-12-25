import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct EditorView: View {
    private enum Drawer { case currency, firstCharge, endDate }

    let subscription: Subscription?
    let onChange: (Bool) -> Void
    let onSave: (Subscription, String?) -> Void
    let onDelete: (Subscription.ID) -> Void
    let onDetect: () -> Void
    let onClose: () -> Void

    @State private var draft: SubscriptionDraft
    @State private var search = AppSearch()
    @State private var openDrawer: Drawer?
    @State private var showsDetails = false
    @State private var isConfirmingDelete = false
    @Environment(IconLibrary.self) private var icons
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette
    @FocusState private var isNameFocused: Bool

    init(
        subscription: Subscription?,
        day: CalendarDay,
        mainCurrency: String,
        onChange: @escaping (Bool) -> Void = { _ in },
        onSave: @escaping (Subscription, String?) -> Void,
        onDelete: @escaping (Subscription.ID) -> Void,
        onDetect: @escaping () -> Void = {},
        onClose: @escaping () -> Void
    ) {
        self.subscription = subscription
        self.onChange = onChange
        self.onSave = onSave
        self.onDelete = onDelete
        self.onDetect = onDetect
        self.onClose = onClose
        _draft = State(initialValue: SubscriptionDraft(subscription, day: day, mainCurrency: mainCurrency))
    }

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: title) {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                if let subscription { deleteButton(subscription.id) }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    SegmentedChoice(
                        options: [(.subscription, "Subscription"), (.usage, "AI usage")],
                        selection: Binding { draft.kind } set: { draft.choose($0) })
                    switch draft.kind {
                    case .subscription:
                        nameRow
                        if let provider = draft.suggestedUsage { usageHint(for: provider) }
                        AppStrip(listings: suggestions, selection: draft.appID, onSelect: pick)
                            .padding(.horizontal, -Metrics.margin)
                    case .usage:
                        if subscription == nil {
                            Button(action: onDetect) { Text("Detect AI tools").frame(maxWidth: .infinity) }
                                .buttonStyle(SecondaryButtonStyle(height: 34))
                        }
                        ServicePicker(draft: $draft)
                        if draft.usage != nil { nameRow }
                        UsageFields(draft: $draft, savedProvider: subscription?.usage)
                    }
                    if draft.kind == .subscription || draft.usage != nil {
                        if draft.showsCharges { chargeRows }
                        detailsRow
                    }
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 18)
                .padding(.bottom, 14)
            }
            .scrollIndicators(.never)
            saveButton
        }
        .labeledContentStyle(StackedFieldStyle())
        .animation(Motion.quick, value: openDrawer)
        .animation(Motion.quick, value: showsDetails)
        .animation(Motion.quick, value: draft.hasEndDate)
        .animation(Motion.quick, value: draft.kind)
        .animation(Motion.quick, value: draft.usage)
        .animation(Motion.quick, value: draft.hasCharges)
        .animation(Motion.quick, value: draft.suggestedUsage)
        .task(id: SearchInput(name: draft.name, kind: draft.kind)) {
            guard draft.kind == .subscription else { return }
            await search.update(for: draft.name, in: icons.catalog)
            guard !Task.isCancelled else { return }
            draft.suggest(from: search.results)
        }
        .task(id: draft.usage) {
            guard draft.kind == .usage, draft.listing == nil, let id = draft.usage?.profile.appID, draft.appID == id,
                  let app = try? await icons.catalog.listings(for: [id]).first
            else { return }
            draft.show(app)
        }
        .task { await icons.loadPopular() }
        .onChange(of: draft.isChanged, initial: true) { onChange(draft.isChanged) }
        .onChange(of: draft.name) { draft.nameChanged() }
        .onAppear { isNameFocused = subscription == nil }
        .onExitCommand(perform: onClose)
    }

    private struct SearchInput: Equatable {
        let name: String
        let kind: SubscriptionDraft.Kind
    }

    private var title: String {
        switch (draft.kind, subscription == nil) {
        case (.subscription, true): "Add subscription"
        case (.subscription, false): "Edit subscription"
        case (.usage, true): "Add AI usage"
        case (.usage, false): "Edit AI usage"
        }
    }

    private func usageHint(for provider: UsageProvider) -> some View {
        Button { draft.choose(SubscriptionDraft.Kind.usage) } label: {
            Text("Show \(provider.profile.planName) limits too")
        }
        .buttonStyle(PillButtonStyle())
        .transition(drawerTransition)
    }

    @ViewBuilder
    private var chargeRows: some View {
        priceRow
        LabeledContent("Billed") {
            SegmentedChoice(options: BillingCycle.allCases.map { ($0, $0.label) }, selection: $draft.cycle)
        }
        dateRow
    }

    private var suggestions: [AppListing] {
        search.results.isEmpty ? icons.popular : search.results
    }

    private func pick(_ listing: AppListing) {
        draft.name = listing.brandName
        draft.choose(listing)
        Haptics.tick()
    }

    private var nameRow: some View {
        HStack(spacing: 20) {
            PreviewIcon(draft: draft)
            LabeledContent("Name") {
                TextField("Name", text: $draft.name, prompt: Text("Netflix, Spotify, your gym…"))
                    .focused($isNameFocused)
                    .themedField(height: 34, isFocused: isNameFocused)
            }
        }
    }

    private var priceRow: some View {
        VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: 8) {
                LabeledContent("Price") {
                    TextField("Price", value: $draft.price, format: .number, prompt: Text("9.99"))
                        .themedField(height: 34)
                }
                LabeledContent("Currency") {
                    DrawerButton(text: currency.format.menuLabel(for: draft.currency), isOpen: openDrawer == .currency) {
                        toggle(.currency)
                    }
                }
                .frame(width: 118)
            }
            if openDrawer == .currency {
                CurrencyDrawer(selection: draft.currency) { code in
                    if let code { draft.currency = code }
                    openDrawer = nil
                }
                .transition(drawerTransition)
            }
        }
    }

    private var dateRow: some View {
        LabeledContent("First payment") {
            VStack(spacing: 8) {
                let day = CalendarDay(draft.firstCharge)
                DrawerButton(text: day.fullLabel, isOpen: openDrawer == .firstCharge) { toggle(.firstCharge) }
                if openDrawer == .firstCharge {
                    CalendarDrawer(selection: day) { picked in
                        draft.firstCharge = picked.date()
                        openDrawer = nil
                    }
                    .transition(drawerTransition)
                }
                HStack {
                    Text("End date?").themedText(size: 12).foregroundStyle(palette.secondaryText)
                    Spacer()
                    Toggle("End date", isOn: $draft.hasEndDate).toggleStyle(ThemedToggleStyle())
                }
                .padding(.top, 4)
                if draft.hasEndDate { endDateFields(after: day) }
            }
        }
    }

    @ViewBuilder
    private func endDateFields(after first: CalendarDay) -> some View {
        let day = CalendarDay(draft.endDate)
        DrawerButton(text: day.fullLabel, isOpen: openDrawer == .endDate) { toggle(.endDate) }
            .transition(drawerTransition)
        if openDrawer == .endDate {
            CalendarDrawer(selection: day, minimum: first) { picked in
                draft.endDate = picked.date()
                openDrawer = nil
            }
            .transition(drawerTransition)
        }
    }

    private var detailsRow: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button { showsDetails.toggle() } label: {
                HStack(spacing: 6) {
                    Text("More details").themedText(size: 12, weight: .medium)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .rotationEffect(.degrees(showsDetails ? 180 : 0))
                }
                .foregroundStyle(palette.secondaryText)
            }
            .buttonStyle(PressableStyle())
            if showsDetails {
                DetailsSection(draft: $draft).transition(drawerTransition)
            }
        }
    }

    private var saveButton: some View {
        Button {
            guard let result = draft.subscription else { return }
            Haptics.tick()
            onSave(result, draft.newAPIKey)
        } label: {
            Text(subscription != nil ? "Save" : draft.kind == .subscription ? "Add to calendar" : "Add AI usage").frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryButtonStyle(height: 38))
        .keyboardShortcut(.defaultAction)
        .disabled(draft.subscription == nil)
        .padding(.horizontal, Metrics.margin)
        .padding(.vertical, 14)
    }

    private func deleteButton(_ id: Subscription.ID) -> some View {
        Button(isConfirmingDelete ? "Delete it" : "Delete", role: .destructive) {
            if isConfirmingDelete { onDelete(id) }
            isConfirmingDelete = true
        }
        .buttonStyle(SecondaryButtonStyle(height: 28))
        .animation(Motion.quick, value: isConfirmingDelete)
    }

    private var drawerTransition: AnyTransition {
        .scale(scale: 0.96, anchor: .top).combined(with: .opacity)
    }

    private func toggle(_ drawer: Drawer) {
        openDrawer = openDrawer == drawer ? nil : drawer
    }
}
