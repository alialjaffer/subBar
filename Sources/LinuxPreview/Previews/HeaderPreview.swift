import GtkKit
import SubbarLinuxStyle
import SubbarLinuxUI

@MainActor
enum HeaderPreview {
    static func build(_ context: AppContext) -> Widget {
        Box(.vertical, spacing: 12, children: [
            headerBar(
                title: "Subbar",
                leading: [iconButton(.chevronLeft, label: "Back") {}],
                trailing: [iconButton(.plus, label: "Add subscription") {}, iconButton(.gearshape, label: "Settings") {}]),
            Label("Header with leading, title and trailing buttons").css("text-11", "secondary").wrap(),
        ])
    }
}
