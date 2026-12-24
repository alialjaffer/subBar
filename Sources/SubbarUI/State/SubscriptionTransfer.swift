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
        FilePanels.save(.commaSeparatedText, name: "Subbar subscriptions.csv") { file in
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
                guard sheet.hasChanges else {
                    explain("Nothing to import", "Everything in this file is already in Subbar.")
                    return
                }
                if confirm(sheet) { transfer.apply(sheet) }
            } catch {
                explain("The file was not imported", error.localizedDescription)
            }
        }
    }

    private func confirm(_ sheet: SheetImport) -> Bool {
        let alert = NSAlert()
        alert.messageText = "Import these subscriptions?"
        alert.informativeText = transfer.summary(for: sheet)
        alert.addButton(withTitle: "Import")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func explain(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}
