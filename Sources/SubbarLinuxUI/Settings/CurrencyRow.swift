import GtkKit

@MainActor
func currencyRow(
    symbol: String, name: String, code: String, isSelected: Bool, onPick: @escaping @MainActor () -> Void
) -> Widget {
    let accent = isSelected ? ["accent-text"] : []
    let content = Box(.horizontal, spacing: 6, children: [
        Label(symbol).css("text-13-semibold").css(classes: accent).xalign(0).sizeRequest(width: 38),
        Label(name).css("text-12-5").css(classes: accent).xalign(0).ellipsize(.end).hexpand(),
        Label(code).css("text-11").css(classes: isSelected ? ["accent-text"] : ["secondary"]),
    ])
    return Button(child: content, onClick: onPick)
        .css("popover-row")
        .sizeRequest(height: 28)
        .accessibleLabel("\(name), \(code)")
}
