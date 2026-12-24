import Foundation
import GtkKit
import SubbarCore

@MainActor
final class EditorCurrencyDrawer: Box {
    private let model: EditorModel
    private let selection: String
    private let list = Box(.vertical)
    private var query = ""

    init(model: EditorModel, selection: String) {
        self.model = model
        self.selection = selection
        super.init(.vertical, spacing: 6)
        css("calendar-popover")
        let search = Entry(placeholder: "Riyal, euro, USD…")
            .themedField()
            .accessibleLabel("Search currencies")
        search.onChange { [weak self] text in self?.search(text) }
        append(search)
        append(ScrollArea(list).sizeRequest(height: 158))
        rebuild()
    }

    private func search(_ text: String) {
        query = text
        rebuild()
    }

    private func rebuild() {
        list.removeAll()
        for code in codes {
            list.append(row(code))
        }
    }

    private func row(_ code: String) -> Button {
        let format = model.context.currency.format
        let isSelected = selection == code
        let symbol = Label(format.symbol(for: code)).css("text-13-semibold").xalign(0)
            .sizeRequest(width: 38)
        let title = Label(name(of: code)).css("text-12-5").ellipsize(.end).xalign(0).hexpand()
        let codeLabel = Label(code).css("text-11", "secondary")
        let content = Box(.horizontal, spacing: 6, children: [symbol, title, codeLabel]).align(vertical: .center)
        let button = Button(child: content) { [model] in
            model.edit { $0.currency = code }
            model.closeDrawers()
        }
        .css("popover-row")
        .sizeRequest(height: 28)
        .accessibleLabel(name(of: code))
        EditorCSS.set("selected", on: button, isSelected)
        return button
    }

    private var codes: [String] {
        guard query.isEmpty else {
            return Locale.commonISOCurrencyCodes.filter {
                $0.localizedCaseInsensitiveContains(query) || name(of: $0).localizedCaseInsensitiveContains(query)
            }
        }
        let first = [model.context.currency.main, "USD", "EUR", "GBP"].reduce(into: [String]()) { codes, code in
            if !codes.contains(code) { codes.append(code) }
        }
        return first + Locale.commonISOCurrencyCodes.filter { !first.contains($0) }
    }

    private func name(of code: String) -> String {
        Locale.current.localizedString(forCurrencyCode: code) ?? code
    }
}

@MainActor
func editorCurrencyDrawer(model: EditorModel, selection: String) -> Widget {
    EditorCurrencyDrawer(model: model, selection: selection)
}
