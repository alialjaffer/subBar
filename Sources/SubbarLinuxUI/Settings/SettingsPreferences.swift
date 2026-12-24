import Foundation
import SubbarState

@MainActor
struct SettingsPreferences {
    let defaults: UserDefaults

    var firstWeekday: Int {
        get { defaults.object(forKey: PreferenceKey.firstWeekday) as? Int ?? PreferenceDefault.firstWeekday }
        nonmutating set { defaults.set(newValue, forKey: PreferenceKey.firstWeekday) }
    }

    var showsUpcoming: Bool {
        get { defaults.object(forKey: PreferenceKey.showsUpcoming) as? Bool ?? PreferenceDefault.showsUpcoming }
        nonmutating set { defaults.set(newValue, forKey: PreferenceKey.showsUpcoming) }
    }

    var iconsFollowTheme: Bool {
        get { defaults.bool(forKey: PreferenceKey.iconsFollowTheme) }
        nonmutating set { defaults.set(newValue, forKey: PreferenceKey.iconsFollowTheme) }
    }
}
