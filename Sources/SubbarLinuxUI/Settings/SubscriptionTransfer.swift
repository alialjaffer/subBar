import Foundation
import GtkKit
import SubbarCore
import SubbarState

@MainActor
public struct SubscriptionTransfer {
    private let transfer: SheetTransfer

    public init(store: SubscriptionStore, currency: CurrencyModel, finder: AppFinder) {
        transfer = SheetTransfer(store: store, currency: currency, finder: finder)
    }

    public func exportFile() async {
        guard let file = await Dialogs.saveFile(name: "Subbar subscriptions.csv") else { return }
        do {
            try transfer.exportData().write(to: file, options: .atomic)
        } catch {
            await explain("The file was not saved", error.localizedDescription)
        }
    }

    public func importFile() async {
        let filter = FileFilter(name: "CSV", patterns: ["*.csv"])
        guard let file = await Dialogs.openFile(filter: filter, title: "Choose a CSV file with subscriptions") else {
            return
        }
        do {
            let sheet = try transfer.read(Data(contentsOf: file))
            guard transfer.hasAnythingToImport(sheet) else {
                await explain("Nothing to import", "Everything in this file is already in Subbar.")
                return
            }
            if let chosen = await confirm(sheet) { transfer.apply(chosen) }
        } catch {
            await explain("The file was not imported", error.localizedDescription)
        }
    }

    private func confirm(_ sheet: SheetImport) async -> SheetImport? {
        let rows = sheet.lookalikes.map { pair in
            (id: pair.id, text: "Add \(transfer.plan(for: pair.new)). You have \(transfer.plan(for: pair.existing)).")
        }
        let title = sheet.hasChanges ? "Import these subscriptions?" : "You already have these"
        let chosen = await ImportPrompt.choose(title: title, detail: transfer.summary(for: sheet), rows: rows)
        return chosen.map { sheet.adding($0) }
    }

    private func explain(_ title: String, _ detail: String) async {
        _ = await Dialogs.alert(title: title, detail: detail, buttons: ["OK"])
    }
}
