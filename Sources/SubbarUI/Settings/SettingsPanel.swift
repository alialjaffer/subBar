import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct SettingsPanel: View {
    static let width: CGFloat = 212

    let transfer: SubscriptionTransfer
    let onClose: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @Environment(UpdateModel.self) private var updates
    @Environment(\.palette) private var palette
    @AppStorage(PreferenceKey.firstWeekday) private var firstWeekday = PreferenceDefault.firstWeekday
    @AppStorage(PreferenceKey.showsUpcoming) private var showsUpcoming = PreferenceDefault.showsUpcoming
    @State private var launchesAtLogin = LaunchAtLogin.isEnabled
    @State private var loginError: String?
    @State private var showsCurrencies = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Settings").themedTitle(size: 15)
                Spacer()
                IconButton(label: "Close settings", systemImage: "xmark", action: onClose)
            }
            .padding([.horizontal, .top], 14)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    LabeledContent("Main currency") { currencyField }
                    LabeledContent("Week starts on") {
                        SegmentedChoice(options: [7, 1, 2].map { ($0, WeekdayLabels.abbreviated($0)) }, selection: $firstWeekday)
                    }
                    ToggleRow(label: "Show upcoming", isOn: $showsUpcoming)
                    ToggleRow(label: "Open at login", isOn: launchBinding)
                    if let loginError {
                        Text(loginError).themedText(size: 11).foregroundStyle(palette.critical)
                    }
                    LabeledContent("Subscriptions as CSV") {
                        HStack {
                            Button("Export…", action: transfer.exportFile).buttonStyle(SecondaryButtonStyle())
                            Button("Import…", action: transfer.importFile).buttonStyle(SecondaryButtonStyle())
                        }
                    }
                }
                .labeledContentStyle(StackedFieldStyle())
                .padding(14)
            }
            .scrollIndicators(.never)
            .overlay(alignment: .bottom) {
                if let card = updates.card {
                    UpdateCard(card: card, onClose: updates.closeCard)
                        .transition(.scale(scale: 0.96, anchor: .bottom).combined(with: .opacity))
                }
            }
            .zIndex(1)
            UpdateFooter()
            Button("Quit subBar") { NSApplication.shared.terminate(nil) }
                .buttonStyle(SecondaryButtonStyle())
                .padding(14)
        }
        .frame(width: Self.width)
        .animation(Motion.quick, value: showsCurrencies)
        .animation(Motion.quick, value: updates.card)
    }

    private var currencyField: some View {
        VStack(spacing: 8) {
            let label = currency.format.menuLabel(for: currency.main)
            DrawerButton(text: currency.chosen == nil ? "Automatic, \(label)" : label, isOpen: showsCurrencies) {
                showsCurrencies.toggle()
            }
            if showsCurrencies {
                CurrencyDrawer(selection: currency.chosen, automatic: currency.detected) { code in
                    currency.chosen = code
                    showsCurrencies = false
                }
                .transition(.scale(scale: 0.96, anchor: .top).combined(with: .opacity))
            }
        }
    }

    private var launchBinding: Binding<Bool> {
        Binding {
            launchesAtLogin
        } set: { enabled in
            do {
                try LaunchAtLogin.set(enabled)
                loginError = nil
            } catch {
                loginError = error.localizedDescription
            }
            launchesAtLogin = LaunchAtLogin.isEnabled
        }
    }
}
