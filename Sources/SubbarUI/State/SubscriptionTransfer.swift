import AppKit
import SubbarCore
import SubbarDesign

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
        let choices = sheet.lookalikes.map { pair in
            NSButton(checkboxWithTitle: "Add \(plan(pair.new)). You have \(plan(pair.existing)).", target: nil, action: nil)
        }
        let alert = NSAlert()
        alert.messageText = sheet.hasChanges ? "Import these subscriptions?" : "You already have these"
        alert.informativeText = summary(of: sheet)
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

    private func plan(_ subscription: Subscription) -> String {
        let name = [subscription.name, subscription.badge].compactMap { $0 }.joined(separator: " ")
        let price = currency.format.string(subscription.price, in: subscription.currency)
        return "\(name), \(price) from \(subscription.firstCharge.mediumLabel)"
    }

    private func summary(of sheet: SheetImport) -> String {
        var lines = [
            (sheet.addedCount, "will be added"), (sheet.updatedCount, "will be changed to match the file"),
            (sheet.unchangedCount, "stay the same"),
        ].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }
        if !sheet.lookalikes.isEmpty {
            lines.append("These look like plans you already have. Check the ones that you want to add as well.")
        }
        return lines.joined(separator: "\n")
    }

    private func explain(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}
