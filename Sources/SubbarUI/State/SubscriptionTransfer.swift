import AppKit
import SubbarCore

@MainActor
struct SubscriptionTransfer {
    let store: SubscriptionStore
    let currency: CurrencyModel
    let finder: AppFinder

    func exportFile() {
        FilePanels.save(.commaSeparatedText, name: "Subbar subscriptions.csv") { file in
            do {
                try SubscriptionSheet.data(for: store.subscriptions).write(to: file, options: .atomic)
            } catch {
                explain("The file was not saved", error.localizedDescription)
            }
        }
    }

    func importFile() {
        FilePanels.open(.commaSeparatedText, message: "Choose a CSV file with subscriptions") { file in
            do {
                let sheet = try SheetImport(
                    Data(contentsOf: file), into: store.subscriptions, currency: currency.main)
                guard sheet.hasChanges else {
                    explain("Nothing to import", "Everything in this file is already in Subbar.")
                    return
                }
                if confirm(sheet), store.apply(sheet) { findApps(for: sheet.addedWithoutApp) }
            } catch {
                explain("The file was not imported", error.localizedDescription)
            }
        }
    }

    private func findApps(for names: [UUID: String]) {
        Task {
            await finder.find(Set(names.values)) { found in
                await store.setApps(names.compactMapValues { found[$0] })
            }
        }
    }

    private func confirm(_ sheet: SheetImport) -> Bool {
        let alert = NSAlert()
        alert.messageText = "Import these subscriptions?"
        alert.informativeText = [
            (sheet.addedCount, "will be added"), (sheet.updatedCount, "will be changed to match the file"),
            (sheet.unchangedCount, "stay the same"),
        ].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: "\n")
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
