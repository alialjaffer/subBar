import SubbarCore
import SwiftUI

package struct Palette {
    package let background: Color
    package let card: Color
    package let cardEdge: Color
    package let border: Color
    package let control: Color
    package let badge: Color
    package let text: Color
    package let secondaryText: Color
    package let mutedText: Color
    package let accent: Color
    package let accentText: Color
    package let good: Color
    package let warning: Color
    package let critical: Color
    package var style = ThemeStyle()
    package var highlight: Color
    package var highlightText: Color
    package var washes: [Color] = []
    package var shadow = Color.black
    package var isLight = false
    package var iconTint: IconTint?
    package var ringColor: Color?
    package var picture: Image?
    package var warningText = Color.orange
    package var criticalText = Color.red

    package static let system = Palette(
        background: Color(nsColor: .windowBackgroundColor), card: Color(nsColor: .controlBackgroundColor),
        cardEdge: Color(nsColor: .underPageBackgroundColor), border: Color(nsColor: .separatorColor),
        control: Color(nsColor: .quaternarySystemFill), badge: Color(nsColor: .windowBackgroundColor),
        text: Color(nsColor: .labelColor), secondaryText: Color(nsColor: .secondaryLabelColor),
        mutedText: Color(nsColor: .tertiaryLabelColor), accent: Color(nsColor: .labelColor),
        accentText: Color(nsColor: .windowBackgroundColor), good: .green, warning: .orange, critical: .red,
        highlight: Color(nsColor: .labelColor), highlightText: Color(nsColor: .windowBackgroundColor))
}

extension Palette {
    package init(_ colors: ThemeColors, style: ThemeStyle) {
        let isLight = colors.background.luminance > 0.4
        self.init(
            background: Color(colors.background), card: Color(colors.card), cardEdge: Color(colors.cardEdge),
            border: Color(colors.border), control: Color(colors.control), badge: Color(colors.badge),
            text: Color(colors.text), secondaryText: Color(colors.secondaryText),
            mutedText: Color(colors.mutedText), accent: Color(colors.accent),
            accentText: Color(colors.accentText), good: Color(colors.good), warning: Color(colors.warning),
            critical: Color(colors.critical), style: style,
            highlight: Color(colors.highlight ?? colors.accent),
            highlightText: Color(colors.highlightText ?? colors.accentText),
            washes: (colors.washes ?? [colors.accent]).map(Color.init),
            shadow: isLight ? Color(colors.text) : .black, isLight: isLight,
            iconTint: IconTint(shadow: colors.control, highlight: colors.accent),
            ringColor: colors.rings.map(Color.init),
            warningText: Color(colors.readable(colors.warning)), criticalText: Color(colors.readable(colors.critical)))
    }
}

extension Palette {
    @MainActor
    package init(_ theme: Theme, _ appearance: Theme.Appearance) {
        self.init(theme.colors(for: appearance), style: theme.style)
        if theme.style.backdrop == .picture { picture = theme.content.picture.flatMap(PictureCache.image).map(Image.init(nsImage:)) }
    }
}

@MainActor
private enum PictureCache {
    private static var latest: (data: Data, image: NSImage)?

    static func image(_ data: Data) -> NSImage? {
        if let latest, latest.data == data { return latest.image }
        guard let image = NSImage(data: data) else { return nil }
        latest = (data, image)
        return image
    }
}

extension Color {
    package init(_ hex: HexColor) {
        self.init(
            red: Double(hex.red) / 255, green: Double(hex.green) / 255, blue: Double(hex.blue) / 255)
    }
}

extension Palette {
    package func corner(_ radius: CGFloat) -> CGFloat {
        radius >= 100 ? (style.radius < 4 ? style.radius : radius) : radius * style.radius / 18
    }

    package func shape(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: corner(radius), style: .continuous)
    }

    package var track: Color { style.backdrop != .none ? border : control }
    package var softTrack: Color { mutedText.opacity(0.3) }

    package func meterTint(_ remainingPercent: Double) -> Color {
        switch remainingPercent {
        case ...10: critical
        case ...30: warning
        default: good
        }
    }

    package func meterText(_ remainingPercent: Double) -> Color {
        switch remainingPercent {
        case ...10: criticalText
        case ...30: warningText
        default: text
        }
    }

    package var button: RoundedRectangle { shape(style.buttons == .pill ? 100 : 8) }

}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.system
}

extension EnvironmentValues {
    package var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension Color {
    package init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
