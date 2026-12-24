import GtkKit
import SubbarLinuxUI
import SubbarState

@MainActor
enum PanelHarness {
    static func screens() -> Screens {
        Screens(
            overview: { route -> Widget in
                Box(.vertical, spacing: 8, children: [
                    Button("Open settings", onClick: { route.toggleSidePanel(.settings) }),
                    Label("Main column").css("text-12"),
                ])
                .margin(16)
            },
            settings: { _ -> Widget in
                Label("Settings panel").css("text-12").margin(16)
            })
    }
}
