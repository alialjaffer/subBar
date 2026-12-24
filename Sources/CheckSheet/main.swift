import Foundation
import SubbarCore

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: CheckSheet <CSV file>\n".utf8))
    exit(64)
}

do {
    let data = try Data(contentsOf: URL(filePath: CommandLine.arguments[1]))
    let sheet = try SheetImport(data, into: [], currency: "USD")
    for subscription in sheet.subscriptions {
        print("\(subscription.name): \(subscription.price) \(subscription.currency) \(subscription.cycle.rawValue)")
    }
    print("\(sheet.addedCount) subscriptions are ready to import.")
} catch {
    FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
    exit(1)
}
