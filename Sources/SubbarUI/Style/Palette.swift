import SubbarCore
import SwiftUI

struct Palette {
    let background: Color
    let card: Color
    let cardEdge: Color
    let border: Color
    let control: Color
    let badge: Color
    let text: Color
    let secondaryText: Color
    let mutedText: Color
    let accent: Color
    let accentText: Color
    let good: Color
    let warning: Color
    let critical: Color

    static let system = Palette(
        background: Color(nsColor: .windowBackgroundColor), card: Color(nsColor: .controlBackgroundColor),
        cardEdge: Color(nsColor: .underPageBackgroundColor), border: Color(nsColor: .separatorColor),
        control: Color(nsColor: .quaternarySystemFill), badge: Color(nsColor: .windowBackgroundColor),
        text: Color(nsColor: .labelColor), secondaryText: Color(nsColor: .secondaryLabelColor),
        mutedText: Color(nsColor: .tertiaryLabelColor), accent: Color(nsColor: .labelColor),
        accentText: Color(nsColor: .windowBackgroundColor), good: .green, warning: .orange, critical: .red)
}

extension Palette {
    init(_ colors: ThemeColors) {
        self.init(
            background: Color(colors.background), card: Color(colors.card), cardEdge: Color(colors.cardEdge),
            border: Color(colors.border), control: Color(colors.control), badge: Color(colors.badge),
            text: Color(colors.text), secondaryText: Color(colors.secondaryText),
            mutedText: Color(colors.mutedText), accent: Color(colors.accent),
            accentText: Color(colors.accentText), good: Color(colors.good), warning: Color(colors.warning),
            critical: Color(colors.critical))
    }
}

extension Color {
    fileprivate init(_ hex: HexColor) {
        self.init(
            red: Double(hex.red) / 255, green: Double(hex.green) / 255, blue: Double(hex.blue) / 255)
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.system
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}
