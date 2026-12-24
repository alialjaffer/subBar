import SubbarDesign
import SwiftUI

extension View {
    func paidAnimation(isPaid: Bool) -> some View {
        modifier(PaidAnimation(isPaid: isPaid))
    }
}

private struct PaidAnimation: ViewModifier {
    private struct Pose {
        var scale = 1.0
        var lift = 0.0
        var shift = 0.0
        var angle = 0.0
        var ringScale = 0.5
        var ringOpacity = 0.0
    }

    let isPaid: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.palette) private var palette

    @ViewBuilder
    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            animated(content)
        }
    }

    private func animated(_ content: Content) -> some View {
        let ringColor = palette.good
        let paid = isPaid
        return content.keyframeAnimator(initialValue: Pose(), trigger: isPaid) { view, pose in
            view
                .scaleEffect(pose.scale)
                .rotationEffect(.degrees(pose.angle))
                .offset(x: pose.shift, y: pose.lift)
                .background {
                    Circle()
                        .strokeBorder(ringColor, lineWidth: 2.5)
                        .scaleEffect(pose.ringScale)
                        .opacity(pose.ringOpacity)
                }
        } keyframes: { _ in
            KeyframeTrack(\.scale) {
                CubicKeyframe(paid ? 0.8 : 0.9, duration: 0.09)
                SpringKeyframe(paid ? 1.24 : 0.94, duration: 0.2, spring: .bouncy)
                SpringKeyframe(1, duration: 0.32, spring: .bouncy)
            }
            KeyframeTrack(\.lift) {
                LinearKeyframe(0, duration: 0.08)
                CubicKeyframe(paid ? -8 : 2, duration: 0.16)
                SpringKeyframe(0, duration: 0.36, spring: .bouncy)
            }
            KeyframeTrack(\.angle) {
                CubicKeyframe(paid ? -9 : 0, duration: 0.14)
                CubicKeyframe(paid ? 8 : 0, duration: 0.14)
                SpringKeyframe(0, duration: 0.3, spring: .bouncy)
            }
            KeyframeTrack(\.shift) {
                CubicKeyframe(paid ? 0 : -4, duration: 0.07)
                CubicKeyframe(paid ? 0 : 4, duration: 0.09)
                CubicKeyframe(paid ? 0 : -2, duration: 0.08)
                CubicKeyframe(0, duration: 0.1)
            }
            KeyframeTrack(\.ringScale) {
                LinearKeyframe(0.5, duration: 0.1)
                CubicKeyframe(1.9, duration: 0.42)
            }
            KeyframeTrack(\.ringOpacity) {
                LinearKeyframe(0, duration: 0.09)
                MoveKeyframe(paid ? 0.9 : 0)
                CubicKeyframe(0, duration: 0.43)
            }
        }
    }
}
