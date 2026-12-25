import GtkKit
import SubbarCore
import SubbarState

@MainActor
package struct Screens {
    package typealias Builder = @MainActor (ScreenRoute) -> Widget

    package var overview: Builder?
    package var editor: (@MainActor (ScreenRoute, Subscription?, CalendarDay) -> Widget)?
    package var detecting: (@MainActor (ScreenRoute, CalendarDay) -> Widget)?
    package var all: Builder?
    package var statistics: Builder?
    package var settings: Builder?
    package var themes: Builder?

    package init(
        overview: Builder? = nil,
        editor: (@MainActor (ScreenRoute, Subscription?, CalendarDay) -> Widget)? = nil,
        detecting: (@MainActor (ScreenRoute, CalendarDay) -> Widget)? = nil,
        all: Builder? = nil,
        statistics: Builder? = nil,
        settings: Builder? = nil,
        themes: Builder? = nil
    ) {
        self.overview = overview
        self.editor = editor
        self.detecting = detecting
        self.all = all
        self.statistics = statistics
        self.settings = settings
        self.themes = themes
    }
}
