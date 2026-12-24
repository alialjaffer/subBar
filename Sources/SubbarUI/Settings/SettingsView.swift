import SubbarDesign
import SwiftUI

struct SettingsView: View {
    let onClose: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette
    @AppStorage(PreferenceKey.firstWeekday) private var firstWeekday = PreferenceDefault.firstWeekday
    @AppStorage(PreferenceKey.showsUpcoming) private var showsUpcoming = PreferenceDefault.showsUpcoming
    @State private var launchesAtLogin = LaunchAtLogin.isEnabled
    @State private var loginError: String?
    @State private var showsCurrencies = false

    var body: some View {
        VStack(spacing: 0) {
            HeaderBar(title: "Settings") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                EmptyView()
            }
            VStack(alignment: .leading, spacing: 18) {
                LabeledContent("Main currency") { currencyField }
                LabeledContent("Week starts on") {
                    SegmentedChoice(options: [7, 1, 2].map { ($0, WeekdayLabels.full($0)) }, selection: $firstWeekday)
                }
                toggle("Show upcoming", isOn: $showsUpcoming)
                toggle("Open at login", isOn: launchBinding)
                if let loginError {
                    Text(loginError).font(.system(size: 11)).foregroundStyle(palette.critical)
                }
            }
            .labeledContentStyle(StackedFieldStyle())
            .padding(Metrics.margin)
            Spacer()
            Button("Quit Subbar") { NSApplication.shared.terminate(nil) }.buttonStyle(SecondaryButtonStyle())
            Text("Version \(version)")
                .font(.system(size: 11))
                .foregroundStyle(palette.secondaryText)
                .padding(Metrics.margin)
        }
        .animation(Motion.quick, value: showsCurrencies)
        .onExitCommand(perform: onClose)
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

    private func toggle(_ label: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(label).themedLabel(size: 12.5).foregroundStyle(palette.text)
            Spacer()
            Toggle(label, isOn: isOn).toggleStyle(ThemedToggleStyle())
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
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
