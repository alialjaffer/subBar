import GtkKit
import SubbarCore

extension HexColor {
    var rgba: RGBA {
        rgba(alpha: 1)
    }

    func rgba(alpha: Double = 1) -> RGBA {
        RGBA(red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255, alpha: alpha)
    }
}

extension RGBA {
    func withAlpha(_ alpha: Double) -> RGBA {
        RGBA(red: red, green: green, blue: blue, alpha: alpha)
    }
}
