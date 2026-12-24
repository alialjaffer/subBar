import Foundation
import SubbarCore

public struct LinuxPalette: Hashable, Sendable {
    public let background: HexColor
    public let card: HexColor
    public let cardEdge: HexColor
    public let border: HexColor
    public let control: HexColor
    public let badge: HexColor
    public let text: HexColor
    public let secondaryText: HexColor
    public let mutedText: HexColor
    public let accent: HexColor
    public let accentText: HexColor
    public let good: HexColor
    public let warning: HexColor
    public let critical: HexColor
    public let highlight: HexColor
    public let highlightText: HexColor
    public let washes: [HexColor]
    public let rings: HexColor?
    public let iconTintShadow: HexColor
    public let iconTintHighlight: HexColor
    public let shadow: HexColor
    public let isLight: Bool
    public let style: ThemeStyle
    public let picture: Data?

    public init(_ colors: ThemeColors, style: ThemeStyle, picture: Data? = nil) {
        let isLight = colors.background.luminance > 0.4
        background = colors.background
        card = colors.card
        cardEdge = colors.cardEdge
        border = colors.border
        control = colors.control
        badge = colors.badge
        text = colors.text
        secondaryText = colors.secondaryText
        mutedText = colors.mutedText
        accent = colors.accent
        accentText = colors.accentText
        good = colors.good
        warning = colors.warning
        critical = colors.critical
        highlight = colors.highlight ?? colors.accent
        highlightText = colors.highlightText ?? colors.accentText
        washes = colors.washes ?? [colors.accent]
        rings = colors.rings
        iconTintShadow = colors.control
        iconTintHighlight = colors.accent
        shadow = isLight ? colors.text : Self.black
        self.isLight = isLight
        self.style = style
        self.picture = picture
    }

    public init(theme: Theme, appearance: Theme.Appearance) {
        self.init(theme.colors(for: appearance), style: theme.style, picture: theme.content.picture)
    }

    public init(_ theme: Theme, _ appearance: Theme.Appearance) {
        self.init(theme: theme, appearance: appearance)
    }

    public func corner(_ radius: Double) -> Double {
        if radius >= 100 {
            return style.radius < 4 ? style.radius : radius
        }
        return radius * style.radius / 18
    }

    public var buttonCorner: Double {
        corner(style.buttons == .pill ? 100 : 8)
    }

    public var meterTrough: HexColor {
        style.backdrop == .none ? control : border
    }

    public var shadowOpacity: Double {
        isLight ? 0.1 : 0.22
    }

    private static let black = HexColor("#000000")!
}
