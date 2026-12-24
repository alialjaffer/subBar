import Foundation

public struct ThemeColors: Codable, Hashable, Sendable {
    public var background: HexColor
    public var card: HexColor
    public var cardEdge: HexColor
    public var border: HexColor
    public var control: HexColor
    public var badge: HexColor
    public var text: HexColor
    public var secondaryText: HexColor
    public var mutedText: HexColor
    public var accent: HexColor
    public var accentText: HexColor
    public var good: HexColor
    public var warning: HexColor
    public var critical: HexColor
    public var highlight: HexColor?
    public var highlightText: HexColor?
    public var rings: HexColor?
    public var washes: [HexColor]?

    public var filled: ThemeColors {
        var colors = self
        colors.highlight = highlight ?? accent
        colors.highlightText = highlightText ?? accentText
        var pigments = washes ?? []
        for fallback in [accent, good, warning, critical].dropFirst(pigments.count) { pigments.append(fallback) }
        colors.washes = Array(pigments.prefix(4))
        return colors
    }

    public func readable(_ color: HexColor) -> HexColor {
        let steps = stride(from: 0, through: 1, by: 0.1).lazy.map { color.blended(with: text, amount: $0) }
        return steps.first { $0.contrast(with: background) >= 4.5 && $0.contrast(with: control) >= 3 } ?? text
    }

    public var readabilityProblems: [String] {
        let pairs: [(String, HexColor, HexColor)] = [
            ("Text on the background", text, background),
            ("Text on the calendar", text, card),
            ("Text on the main button", accentText, accent),
            ("Text on the selected option", highlightText ?? accentText, highlight ?? accent),
        ]
        return pairs.filter { $0.1.contrast(with: $0.2) < 4.5 }.map(\.0)
    }
}
