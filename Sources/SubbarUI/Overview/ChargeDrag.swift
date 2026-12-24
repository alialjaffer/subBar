import CoreTransferable
import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI
import UniformTypeIdentifiers

extension ChargeDrag: Transferable {
    package static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .subbarCharge)
    }
}

extension UTType {
    fileprivate static let subbarCharge = UTType(exportedAs: "com.subbar.charge")
}

extension View {
    func chargeControl(
        _ charge: Charge, label: String, onClick: @escaping () -> Void, onEdit: @escaping () -> Void
    ) -> some View {
        draggable(ChargeDrag(charge)) {
            SubscriptionDragPreview(name: charge.subscription.name)
        }
        .chargeClicks(label: label, onClick: onClick, onEdit: onEdit)
    }

    func chargeClicks(
        label: String, onClick: @escaping () -> Void, onEdit: @escaping () -> Void
    ) -> some View {
        contentShape(.rect)
            .onTapGesture(perform: onClick)
            .onRightClick(perform: onEdit)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, onClick)
            .accessibilityAction(named: "Edit", onEdit)
    }
}

private struct SubscriptionDragPreview: View {
    let name: String

    @Environment(\.palette) private var palette

    var body: some View {
        Text(name)
            .themedText(size: 12, weight: .semibold)
            .foregroundStyle(palette.accentText)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.accent, in: palette.shape(100))
    }
}
