import Foundation

package enum PreferenceKey {
    package static let currency = "currencyCode"
    package static let firstWeekday = "firstWeekday"
    package static let showsUpcoming = "showsUpcoming"
    package static let theme = "theme"
    package static let iconsFollowTheme = "iconsFollowTheme"
}

package enum PreferenceDefault {
    package static let firstWeekday = 2
    package static let showsUpcoming = false
    package static let theme = "stock/subbar"
}
