import GtkKit
import SubbarCore

extension HexColor {
    var rgba: RGBA {
        rgba(alpha: 1)
    }

    func rgba(alpha: Double) -> RGBA {
        RGBA(red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255, alpha: alpha)
    }
}
