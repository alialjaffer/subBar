import Foundation
import Observation
import SubbarCore
import SubbarState

@MainActor
@Observable
public final class SettingsPreferences {
    package var firstWeekday: Int {
        didSet { defaults.save(firstWeekday, forKey: PreferenceKey.firstWeekday) }
    }
    package var showsUpcoming: Bool {
        didSet { defaults.save(showsUpcoming, forKey: PreferenceKey.showsUpcoming) }
    }
    package var iconsFollowTheme: Bool {
        didSet { defaults.save(iconsFollowTheme, forKey: PreferenceKey.iconsFollowTheme) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        firstWeekday = defaults.object(forKey: PreferenceKey.firstWeekday) as? Int ?? PreferenceDefault.firstWeekday
        showsUpcoming = defaults.object(forKey: PreferenceKey.showsUpcoming) as? Bool ?? PreferenceDefault.showsUpcoming
        iconsFollowTheme = defaults.bool(forKey: PreferenceKey.iconsFollowTheme)
    }
}
