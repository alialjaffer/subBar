import Foundation

public enum PaidMotion {
    public static let duration = 0.4

    public static func pose(at progress: Double, paid: Bool) -> (angle: Double, scale: Double) {
        let time = min(max(progress, 0), 1)
        let swing = sin(time * 2 * .pi) * (1 - time)
        let bump = sin(time * .pi)
        return (angle: paid ? -9 * swing : 0, scale: 1 + (paid ? 0.24 : -0.1) * bump)
    }
}
