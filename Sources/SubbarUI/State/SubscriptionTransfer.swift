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
                guard sheet.hasChanges || !sheet.lookalikes.isEmpty else {
                    explain("Nothing to import", "Everything in this file is already in Subbar.")
                    return
                }
                if let chosen = confirm(sheet), store.apply(chosen) { findApps(for: chosen.addedWithoutApp) }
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

    private func confirm(_ sheet: SheetImport) -> SheetImport? {
        let alert = NSAlert()
        alert.messageText = sheet.hasChanges ? "Import these subscriptions?" : "You already have these"
        alert.informativeText = summary(of: sheet)
        alert.addButton(withTitle: sheet.hasChanges ? "Import" : "Leave them out")
        if !sheet.lookalikes.isEmpty { alert.addButton(withTitle: "Add them too") }
        if sheet.hasChanges { alert.addButton(withTitle: "Cancel") }
        switch alert.runModal() {
        case .alertFirstButtonReturn: return sheet.hasChanges ? sheet : nil
        case .alertSecondButtonReturn where !sheet.lookalikes.isEmpty: return sheet.addingLookalikes()
        default: return nil
        }
    }

    private func summary(of sheet: SheetImport) -> String {
        let counts = [
            (sheet.addedCount, "will be added"), (sheet.updatedCount, "will be changed to match the file"),
            (sheet.unchangedCount, "stay the same"),
        ].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }
        guard !sheet.lookalikes.isEmpty else { return counts.joined(separator: "\n") }
        let names = sheet.lookalikes.map(\.name).formatted(.list(type: .and))
        return (counts + ["Left out, because you already have them with another price or date: \(names)"])
            .joined(separator: "\n")
    }

    private func explain(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}
