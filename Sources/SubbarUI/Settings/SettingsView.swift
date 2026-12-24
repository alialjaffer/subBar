import SwiftUI

struct SettingsView: View {
    let onClose: () -> Void

    @Environment(CurrencyModel.self) private var currency
    @AppStorage(PreferenceKey.firstWeekday) private var firstWeekday = PreferenceDefault.firstWeekday
    @State private var launchesAtLogin = LaunchAtLogin.isEnabled
    @State private var loginError: String?

    var body: some View {
        @Bindable var currency = currency
        VStack(spacing: 0) {
            HeaderBar(title: "Settings") {
                IconButton(label: "Back", systemImage: "chevron.left", action: onClose)
            } trailing: {
                EmptyView()
            }
            VStack(spacing: 12) {
                LabeledContent("Main currency") {
                    CurrencyPicker(selection: $currency.chosen, tag: { Optional($0) }) {
                        Text("Automatic (\(currency.format.menuLabel(for: currency.detected)))").tag(String?.none)
                    }
                }
                LabeledContent("Week starts on") {
                    Picker("Week starts on", selection: $firstWeekday) {
                        ForEach([7, 1, 2], id: \.self) { Text(WeekdayLabels.full($0)).tag($0) }
                    }
                }
                LabeledContent("Open at login") {
                    Toggle("Open at login", isOn: launchBinding).toggleStyle(.switch).controlSize(.small)
                }
                if let loginError {
                    Text(loginError).font(.system(size: 11)).foregroundStyle(.red)
                }
            }
            .labeledContentStyle(FieldRowStyle())
            .padding(Theme.margin)
            Spacer()
            Button("Quit Subbar") { NSApplication.shared.terminate(nil) }
                .controlSize(.large)
            VStack(spacing: 2) {
                Text("Subbar \(version)")
                Link("Exchange rates from Frankfurter", destination: URL(string: "https://frankfurter.dev")!)
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .padding(Theme.margin)
        }
        .onExitCommand(perform: onClose)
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
