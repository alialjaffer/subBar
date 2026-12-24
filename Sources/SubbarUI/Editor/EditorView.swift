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
    let onClose: () -> Void

    @State private var draft: SubscriptionDraft
    @State private var search = AppSearch()
    @State private var openDrawer: Drawer?
    @State private var showsDetails: Bool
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
        onClose: @escaping () -> Void
    ) {
        self.subscription = subscription
        self.onChange = onChange
        self.onSave = onSave
        self.onDelete = onDelete
        self.onClose = onClose
        _draft = State(initialValue: SubscriptionDraft(subscription, day: day, mainCurrency: mainCurrency))
        _showsDetails = State(initialValue: subscription?.usage != nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: subscription == nil ? "Add subscription" : "Edit subscription") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                if let subscription { deleteButton(subscription.id) }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    nameRow
                    AppStrip(listings: suggestions, selection: draft.appID, onSelect: pick)
                        .padding(.horizontal, -Metrics.margin)
                    priceRow
                    LabeledContent("Billed") {
                        SegmentedChoice(options: BillingCycle.allCases.map { ($0, $0.label) }, selection: $draft.cycle)
                    }
                    dateRow
                    detailsRow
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
        .task(id: draft.name) {
            await search.update(for: draft.name, in: icons.catalog)
            draft.suggest(from: search.results)
        }
        .task { await icons.loadPopular() }
        .onChange(of: draft.isChanged, initial: true) { onChange(draft.isChanged) }
        .onChange(of: draft.name) { draft.suggestUsage() }
        .onAppear { isNameFocused = subscription == nil }
        .onExitCommand(perform: onClose)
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
                DetailsSection(draft: $draft, savedProvider: subscription?.usage).transition(drawerTransition)
            }
        }
    }

    private var saveButton: some View {
        Button {
            guard let result = draft.subscription else { return }
            Haptics.tick()
            onSave(result, draft.newAPIKey)
        } label: {
            Text(subscription == nil ? "Add to calendar" : "Save").frame(maxWidth: .infinity)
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
