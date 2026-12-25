import Foundation
import GtkKit
import SubbarCore
import SubbarState

enum ChargeDragPayload {
    private static let prefix = "subbar-charge:"

    static func text(for charge: Charge) -> String {
        guard let data = try? JSONEncoder().encode(ChargeDrag(charge)), let json = String(data: data, encoding: .utf8)
        else { return prefix }
        return prefix + json
    }

    static func drag(from text: String) -> ChargeDrag? {
        guard text.hasPrefix(prefix), let data = String(text.dropFirst(prefix.count)).data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(ChargeDrag.self, from: data)
    }
}

@MainActor
func chargeDragPreview(_ charge: Charge) -> Widget {
    Label(charge.subscription.name).css("drag-preview", "text-12-semibold")
}
