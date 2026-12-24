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
        _ = append(ScrollArea(rowBox).maxHeight(168))
        showRows(matching: "")
    }

    private func showRows(matching query: String) {
        rowBox.removeAll()
        rows = ThemeFontFamilies.filtered(families, query: query).map { name in
            let button = Button(child: Label("").markup(ThemeFontFamilies.markup(for: name)).xalign(0).hexpand()) { [weak self] in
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

enum ThemeFontFamilies {
    static var all: [String] {
        ThemeStyle.Fonts.builtIn + SystemFonts.installed.filter { !ThemeStyle.Fonts.builtIn.contains($0) }
    }

    static func filtered(_ families: [String], query: String) -> [String] {
        query.isEmpty ? families : families.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    static func markup(for family: String) -> String {
        let escaped = family
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
        return "<span font_family=\"\(escaped)\">\(escaped)</span>"
    }
}
