import SubbarCore
import SubbarState

@MainActor
package struct ScreenRoute {
    package let context: AppContext
    package let today: CalendarDay
    package let show: (PanelModel.Screen) -> Void
    package let toggleSidePanel: (PanelModel.SidePanel) -> Void
    package let closeSidePanel: () -> Void
    package let setHasUnsavedSubscription: (Bool) -> Void
}
