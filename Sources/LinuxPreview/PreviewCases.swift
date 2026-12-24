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
        ("all-subscriptions", AllSubscriptionsPreview.build),
        ("statistics", StatisticsPreview.build),
        ("settings", SettingsPreview.build),
        ("themes", ThemesPreview.sidebar),
        ("theme-editor", ThemesPreview.editor),
        ("overview", OverviewPreview.build),
        ("overview-tinted", OverviewPreview.buildTinted),
        ("editor", EditorPreview.build),
    ]

    static var names: [String] { builders.map(\.name) }

    static func builder(named name: String) -> (@MainActor (AppContext) -> Widget)? {
        builders.first { $0.name == name }?.build
    }
}
