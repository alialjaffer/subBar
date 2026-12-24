import SubbarCore
import SubbarState

@MainActor
package struct ScreenRoute {
    package let context: AppContext
    package let overview: OverviewModel
    package let today: CalendarDay
    package let show: @MainActor (PanelModel.Screen) -> Void
    package let toggleSidePanel: @MainActor (PanelModel.SidePanel) -> Void
    package let closeSidePanel: @MainActor () -> Void
    package let setHasUnsavedSubscription: @MainActor (Bool) -> Void
    package let quit: @MainActor () -> Void
}
