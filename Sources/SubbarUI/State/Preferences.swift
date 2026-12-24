import Foundation

enum PreferenceKey {
    static let currency = "currencyCode"
    static let firstWeekday = "firstWeekday"
    static let showsUpcoming = "showsUpcoming"
    static let theme = "theme"
    static let iconsFollowTheme = "iconsFollowTheme"
}

enum PreferenceDefault {
    static let firstWeekday = 2
    static let showsUpcoming = false
    static let theme = "stock/subbar"
}
