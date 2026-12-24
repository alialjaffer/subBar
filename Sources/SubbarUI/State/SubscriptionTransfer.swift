import AppKit
import SubbarCore
import SubbarState

@MainActor
struct SubscriptionTransfer {
    private let transfer: SheetTransfer

    init(store: SubscriptionStore, currency: CurrencyModel, finder: AppFinder) {
        transfer = SheetTransfer(store: store, currency: currency, finder: finder)
    }

    func exportFile() {
        FilePanels.save(.commaSeparatedText, name: "subBar subscriptions.csv") { file in
            do {
                try transfer.exportData().write(to: file, options: .atomic)
            } catch {
                explain("The file was not saved", error.localizedDescription)
            }
        }
    }

    func importFile() {
        FilePanels.open(.commaSeparatedText, message: "Choose a CSV file with subscriptions") { file in
            do {
                let sheet = try transfer.read(Data(contentsOf: file))
                guard transfer.hasAnythingToImport(sheet) else {
                    explain("Nothing to import", "Everything in this file is already in subBar.")
                    return
                }
                if let chosen = confirm(sheet) { transfer.apply(chosen) }
            } catch {
                explain("The file was not imported", error.localizedDescription)
            }
        }
    }

    private func confirm(_ sheet: SheetImport) -> SheetImport? {
        let choices = sheet.lookalikes.map { pair in
            NSButton(
                checkboxWithTitle: "Add \(transfer.plan(for: pair.new)). You have \(transfer.plan(for: pair.existing)).",
                target: nil, action: nil)
        }
        let alert = NSAlert()
        alert.messageText = sheet.hasChanges ? "Import these subscriptions?" : "You already have these"
        alert.informativeText = transfer.summary(for: sheet)
        alert.accessoryView = choices.isEmpty ? nil : stack(choices)
        alert.addButton(withTitle: "Import")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let chosen = zip(sheet.lookalikes, choices).filter { $1.state == .on }.map(\.0.id)
        return sheet.adding(Set(chosen))
    }

    private func stack(_ choices: [NSButton]) -> NSView {
        let stack = NSStackView(views: choices)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.setFrameSize(stack.fittingSize)
        return stack
    }

    private func explain(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}
