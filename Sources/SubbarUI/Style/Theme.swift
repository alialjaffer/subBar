import SwiftUI

enum Theme {
    static let panelSize = CGSize(width: 360, height: 690)
    static let extraUsageRows = 3
    static let margin: CGFloat = 22

    static let panel = adaptive(light: 0xFFFFFF, dark: 0x1B1B1D)
    static let card = adaptive(light: 0xFFFFFF, dark: 0x29292C)
    static let cardUnderlay = adaptive(light: 0xF7F7F8, dark: 0x222224)
    static let hairline = adaptive(light: 0xE6E6E8, dark: 0x3A3A3D)
    static let control = adaptive(light: 0xF3F3F5, dark: 0x303033)
    static let primaryButton = adaptive(light: 0x1C1C1E, dark: 0xF2F2F4)
    static let primaryButtonLabel = adaptive(light: 0xFFFFFF, dark: 0x1C1C1E)
    static let badge = adaptive(light: 0xFFFFFF, dark: 0x4A4A4E)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(Color(hex: isDark ? dark : light))
        })
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
