import GtkKit
import SubbarLinuxUI

@MainActor
enum PreviewCases {
    static let builders: [(name: String, build: @MainActor (AppContext) -> Widget)] = [
        ("header", HeaderPreview.build),
        ("buttons", ButtonsPreview.build),
        ("segmented", SegmentedPreview.build),
        ("fields", FieldsPreview.build),
        ("messages", MessagesPreview.build),
        ("rows", RowsPreview.build),
        ("overview", OverviewPreview.build),
        ("overview-tinted", OverviewPreview.buildTinted),
    ]

    static var names: [String] { builders.map(\.name) }

    static func builder(named name: String) -> (@MainActor (AppContext) -> Widget)? {
        builders.first { $0.name == name }?.build
    }
}
