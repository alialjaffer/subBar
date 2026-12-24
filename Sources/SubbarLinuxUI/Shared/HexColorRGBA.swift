import GtkKit
import SubbarCore

extension RGBA {
    public init(_ color: HexColor) {
        self.init(red: Double(color.red) / 255, green: Double(color.green) / 255, blue: Double(color.blue) / 255)
    }
}
