import GtkKit
import SubbarState

@MainActor
func updateCardSlot(_ updates: UpdateModel) -> Widget {
    Live {
        guard let card = updates.card else { return Box() }
        return updateCard(card) { updates.closeCard() }
    }
    .align(horizontal: .fill, vertical: .end)
    .bind { slot in slot.visible(updates.card != nil) }
}

@MainActor
private func updateCard(_ card: UpdateModel.Card, onClose: @escaping @MainActor () -> Void) -> Widget {
    func line(_ text: String) -> Widget {
        Label(text).css("text-11", "secondary").wrap().ellipsize(.end).lines(4).xalign(0)
    }
    let lines: [Widget] = switch card {
    case .news(let title, let changes, let hidden):
        [Label(title).css("text-12-semibold").xalign(0)] + changes.map(line)
            + (hidden > 0 ? [line("and \(hidden) more")] : [])
    case .problem(let text):
        [line(text)]
    }
    return Box(.vertical, children: [Box(.vertical, spacing: 6, children: lines).margin(12)])
        .css("card")
        .margin(top: 0, leading: 10, bottom: 0, trailing: 10)
        .align(horizontal: .fill, vertical: .end)
        .vexpand()
        .tooltip("Click to close")
        .onClick(onClose)
}
