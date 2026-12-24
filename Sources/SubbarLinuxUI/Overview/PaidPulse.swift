import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
final class PaidPulse {
    private var pending: Set<Charge.ID> = []

    func mark(_ charge: Charge) {
        pending.insert(charge.id)
    }

    func take(_ charge: Charge) -> Bool {
        pending.remove(charge.id) != nil
    }
}

@MainActor
func playPaid(_ tile: RotatedScaled, tilt: Double, paid: Bool) {
    tile.animate(duration: PaidMotion.duration) { [tile] progress in
        let pose = PaidMotion.pose(at: progress, paid: paid)
        tile.setTransform(angleDegrees: -tilt + pose.angle, scale: pose.scale)
    }
}
