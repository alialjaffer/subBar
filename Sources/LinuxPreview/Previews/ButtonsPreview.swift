import GtkKit
import SubbarLinuxUI

@MainActor
enum ButtonsPreview {
    static func build(_ context: AppContext) -> Widget {
        Box(.vertical, spacing: 10, children: [
            Button("Save").buttonRole(.primary),
            Button("Cancel").buttonRole(.secondary),
            Button("Delete").buttonRole(.danger),
            Button("Show all").buttonRole(.pill),
            iconButton(.plus, label: "Add") {}.hexpand(false),
        ])
        .margin(16)
    }
}
