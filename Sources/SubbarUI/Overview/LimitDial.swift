import SubbarCore
import SubbarDesign
import SwiftUI

struct LimitDial: View {
    static let size: CGFloat = 53
    private static let iconSize: CGFloat = 36
    private static let tickCount = 30

    let subscription: Subscription
    let timeLeft: Double?
    let turns: Double
    let isBlocked: Bool

    @Environment(\.palette) private var palette

    var body: some View {
        SubscriptionIcon(subscription, size: Self.iconSize, isRound: true)
            .saturation(isBlocked ? 0 : 1)
            .opacity(isBlocked ? 0.6 : 1)
            .frame(width: Self.size, height: Self.size)
            .background { ring.rotationEffect(.degrees(360 * turns)) }
    }

    @ViewBuilder
    private var ring: some View {
        if let timeLeft {
            let lit = Int((timeLeft * Double(Self.tickCount)).rounded(.up))
            ForEach(0..<Self.tickCount, id: \.self) { tick in
                Capsule()
                    .fill(Self.tickCount - tick <= lit ? (isBlocked ? palette.critical : palette.accent) : palette.softTrack)
                    .frame(width: 1.8, height: 5)
                    .offset(y: 2.5 - Self.size / 2)
                    .rotationEffect(.degrees(Double(tick) * 360 / Double(Self.tickCount)))
            }
        } else {
            Circle().strokeBorder(palette.softTrack, lineWidth: 1.8).padding(4)
        }
    }
}
