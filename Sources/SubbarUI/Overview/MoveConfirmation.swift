import SubbarCore
import SubbarDesign
import SwiftUI

struct MoveConfirmation: View {
    let move: ChargeMove
    let onConfirm: () -> Void
    let onCancel: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).contentShape(.rect).onTapGesture(perform: onCancel)
            VStack(spacing: 12) {
                SubscriptionIcon(move.subscription, size: 48)
                Text("Move \(move.subscription.name)?").font(.system(size: 15, weight: .semibold))
                Text("\(move.from.longLabel) → \(move.to.longLabel)").font(.system(size: 13, weight: .medium))
                Text("This changes the billing date for all \(move.subscription.cycle.rawValue) charges.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.secondaryText)
                HStack {
                    Button("Cancel", action: onCancel)
                        .buttonStyle(SecondaryButtonStyle())
                        .keyboardShortcut(.cancelAction)
                    Button("Move", action: onConfirm)
                        .buttonStyle(PrimaryButtonStyle())
                        .keyboardShortcut(.defaultAction)
                }
                .padding(.top, 4)
            }
            .multilineTextAlignment(.center)
            .padding(20)
            .frame(width: 290)
            .background {
                palette.shape(18)
                    .fill(palette.card)
                    .shadow(color: .black.opacity(0.25), radius: 20, y: 8)
            }
        }
        .accessibilityAddTraits(.isModal)
    }
}
