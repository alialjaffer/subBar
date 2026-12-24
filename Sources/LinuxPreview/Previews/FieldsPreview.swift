import GtkKit
import SubbarLinuxUI

@MainActor
enum FieldsPreview {
    static func build(_ context: AppContext) -> Widget {
        Box(.vertical, spacing: 14, children: [
            ToggleRow(label: "Launch at login", isOn: true) { _ in },
            ToggleRow(label: "Show upcoming", isOn: false) { _ in },
            stackedField("Name", Entry("Netflix").themedField()),
            stackedField("Amount", Entry("17.99").themedField(.large, isInvalid: true)),
        ])
        .margin(16)
    }
}
