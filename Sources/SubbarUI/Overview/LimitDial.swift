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
    let blockedFor: String?
    let isLow: Bool

    @Environment(\.palette) private var palette

    var body: some View {
        SubscriptionIcon(subscription, size: Self.iconSize, isRound: true)
            .overlay { if let blockedFor { wait(blockedFor) } }
            .frame(width: Self.size, height: Self.size)
            .background { ring.rotationEffect(.degrees(360 * turns)) }
    }

    private func wait(_ time: String) -> some View {
        Circle()
            .fill(palette.background.opacity(0.8))
            .overlay {
                Text(time)
                    .themedFigure(size: 13)
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 3)
            }
    }

    @ViewBuilder
    private var ring: some View {
        if let timeLeft {
            let lit = Int((timeLeft * Double(Self.tickCount)).rounded(.up))
            ForEach(0..<Self.tickCount, id: \.self) { tick in
                Capsule()
                    .fill(Self.tickCount - tick <= lit ? (blockedFor == nil ? palette.accent : palette.critical) : palette.softTrack)
                    .frame(width: 1.8, height: 5)
                    .offset(y: 2.5 - Self.size / 2)
                    .rotationEffect(.degrees(Double(tick) * 360 / Double(Self.tickCount)))
            }
        } else {
            Circle().strokeBorder(isLow ? palette.warning : palette.softTrack, lineWidth: 1.8).padding(4)
        }
    }
}
