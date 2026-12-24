import GtkKit
import SubbarCore

@MainActor
public final class ThemeFontList: Box {
    private struct Row {
        let name: String
        let button: Button
    }

    private let families: [String]
    private let selected: @MainActor () -> String
    private let onSelect: @MainActor (String) -> Void
    private let rowBox = Box(.vertical, spacing: 0)
    private var rows: [Row] = []

    public init(
        families: [String],
        selected: @escaping @MainActor () -> String,
        onSelect: @escaping @MainActor (String) -> Void
    ) {
        self.families = families
        self.selected = selected
        self.onSelect = onSelect
        super.init(.vertical, spacing: 6)
        let search = Entry(placeholder: "Search fonts")
            .themedField()
            .accessibleLabel("Search fonts")
            .onChange { [weak self] query in self?.showRows(matching: query) }
        _ = append(search)
        _ = append(ScrollArea(rowBox).sizeRequest(height: 168))
        showRows(matching: "")
    }

    private func showRows(matching query: String) {
        rowBox.removeAll()
        rows = ThemeFontFamilies.filtered(families, query: query).map { name in
            let button = Button(child: Label("").markup(ThemeFontFamilies.markup(for: name)).css("text-13").xalign(0).hexpand()) { [weak self] in
                self?.choose(name)
            }
            .css("popover-row")
            .cssClass("selected", enabled: name == selected())
            .accessibleLabel(name)
            _ = rowBox.append(button)
            return Row(name: name, button: button)
        }
    }

    private func choose(_ name: String) {
        onSelect(name)
        for row in rows {
            _ = row.button.cssClass("selected", enabled: row.name == name)
        }
    }
}
