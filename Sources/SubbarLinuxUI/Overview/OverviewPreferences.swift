import Foundation
import SubbarState

enum OverviewPreferences {
    static var firstWeekday: Int {
        UserDefaults.standard.object(forKey: PreferenceKey.firstWeekday) as? Int ?? PreferenceDefault.firstWeekday
    }

    static var showsUpcoming: Bool {
        UserDefaults.standard.object(forKey: PreferenceKey.showsUpcoming) as? Bool ?? PreferenceDefault.showsUpcoming
    }
}
