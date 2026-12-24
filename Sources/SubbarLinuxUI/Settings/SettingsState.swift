import Observation

@MainActor
@Observable
final class SettingsState {
    var showsCurrencies = false
    var query = ""
    var loginError: String?
    var launchesAtLogin = false
    var firstWeekday = 2

    func toggleCurrencies() {
        if showsCurrencies {
            closeCurrencies()
        } else {
            showsCurrencies = true
        }
    }

    func closeCurrencies() {
        showsCurrencies = false
        query = ""
    }
}
