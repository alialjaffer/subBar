import Foundation
import SubbarCore

enum CSSFonts {
    struct Weight {
        let name: String
        let value: Int
    }

    static let regular = Weight(name: "regular", value: 400)
    static let medium = Weight(name: "medium", value: 500)
    static let semibold = Weight(name: "semibold", value: 600)
    static let bold = Weight(name: "bold", value: 700)

    private static let titleSizes: [Double] = [42, 36, 34, 33.6, 30, 26, 22, 16, 15, 14]
    private static let figureSizes: [Double] = [14, 13, 12, 11, 10.5]
    private static let textSizes: [Double] = [14, 13.5, 13, 12.5, 12, 11.5, 11, 10.5, 10, 9, 8.5, 8, 7]

    static func rules(_ palette: LinuxPalette) -> [String] {
        var rules: [String] = []
        rules.append(roleRule(".title", family: palette.style.fonts.titles, weight: semibold, size: 15, isTitle: true))
        rules.append(roleRule(".text", family: palette.style.fonts.text, weight: regular, size: 13, isTitle: false))
        rules.append(roleRule(".figure", family: palette.style.fonts.numbers, weight: semibold, size: 13, isTitle: false, tabular: true))
        rules.append(roleRule(".number", family: palette.style.fonts.numbers, weight: semibold, size: 13, isTitle: false, tabular: true))
        for size in titleSizes {
            rules.append(comboRule("title", size: size, weight: semibold, family: palette.style.fonts.titles, scale: palette.style.textScale, isTitle: true))
        }
        for size in figureSizes {
            rules.append(comboRule("figure", size: size, weight: semibold, family: palette.style.fonts.numbers, scale: palette.style.textScale, isTitle: false))
            rules.append(comboRule("figure", size: size, weight: regular, family: palette.style.fonts.numbers, scale: palette.style.textScale, isTitle: false))
        }
        for size in textSizes {
            rules.append(comboRule("text", size: size, weight: regular, family: palette.style.fonts.text, scale: palette.style.textScale, isTitle: false))
            rules.append(comboRule("text", size: size, weight: medium, family: palette.style.fonts.text, scale: palette.style.textScale, isTitle: false))
            rules.append(comboRule("text", size: size, weight: semibold, family: palette.style.fonts.text, scale: palette.style.textScale, isTitle: false))
            rules.append(comboRule("text", size: size, weight: bold, family: palette.style.fonts.text, scale: palette.style.textScale, isTitle: false))
        }
        rules.append(contentsOf: colorRules(palette))
        rules.append(contentsOf: tooltipRules(palette))
        return rules
    }

    static func roleRule(
        _ selector: String, family: String, weight: Weight, size: Double, isTitle: Bool, tabular: Bool = false
    ) -> String {
        var lines = [
            "font-family: \(CSSValue.fontFamily(family));",
            "font-weight: \(weight.value);",
        ]
        if let variation = CSSValue.variationSettings(family, weight: weight.value, size: size, isTitle: isTitle) {
            lines.append("font-variation-settings: \(variation);")
        }
        if isTitle, family == "Fraunces" {
            lines.append("letter-spacing: -0.02em;")
        }
        if tabular {
            lines.append("font-feature-settings: \"tnum\";")
        }
        return block(selector, lines)
    }

    static func comboRule(
        _ role: String, size: Double, weight: Weight, family: String, scale: Double, isTitle: Bool
    ) -> String {
        let optical = CSSValue.opticalScale(family)
        let pointSize = size * scale * optical
        var name = "\(role)-\(sizeName(size))"
        if role == "text", weight.value != 400 {
            name += "-\(weight.name)"
        }
        if role == "figure", weight.value != 600 {
            name += "-\(weight.name)"
        }
        var lines = [
            "font-family: \(CSSValue.fontFamily(family));",
            "font-size: \(CSSValue.pixels(pointSize));",
            "font-weight: \(weight.value);",
        ]
        if let variation = CSSValue.variationSettings(family, weight: weight.value, size: pointSize, isTitle: isTitle) {
            lines.append("font-variation-settings: \(variation);")
        }
        if isTitle, family == "Fraunces" {
            lines.append("letter-spacing: \(CSSValue.pixels(size * -0.02));")
        }
        if role == "figure" {
            lines.append("font-feature-settings: \"tnum\";")
        }
        return block(".\(name)", lines)
    }

    static func sizeName(_ size: Double) -> String {
        let text = CSSValue.number(size)
        return text.replacingOccurrences(of: ".", with: "-")
    }

    static func fontLines(
        family: String, size: Double, weight: Int, scale: Double, isTitle: Bool = false, tabular: Bool = false
    ) -> [String] {
        let optical = CSSValue.opticalScale(family)
        let pointSize = size * scale * optical
        var lines = [
            "font-family: \(CSSValue.fontFamily(family));",
            "font-size: \(CSSValue.pixels(pointSize));",
            "font-weight: \(weight);",
        ]
        if let variation = CSSValue.variationSettings(family, weight: weight, size: pointSize, isTitle: isTitle) {
            lines.append("font-variation-settings: \(variation);")
        }
        if isTitle, family == "Fraunces" {
            lines.append("letter-spacing: \(CSSValue.pixels(size * -0.02));")
        }
        if tabular {
            lines.append("font-feature-settings: \"tnum\";")
        }
        return lines
    }

    private static func colorRules(_ palette: LinuxPalette) -> [String] {
        [
            block(".secondary", ["color: \(CSSValue.hex(palette.secondaryText));"]),
            block(".muted", ["color: \(CSSValue.hex(palette.mutedText));"]),
            block(".link", ["text-decoration: underline;"]),
            block(".on-accent", ["color: \(CSSValue.hex(palette.accentText));"]),
            block(".accent-text", ["color: \(CSSValue.hex(palette.accent));"]),
            block(".highlight-text", ["color: \(CSSValue.hex(palette.highlightText));"]),
            block(".highlight-icon", ["color: \(CSSValue.hex(palette.highlight));"]),
            block(".good-text", ["color: \(CSSValue.hex(palette.good));"]),
            block(".warning-text", ["color: \(CSSValue.hex(palette.warning));"]),
            block(".critical-text", ["color: \(CSSValue.hex(palette.critical));"]),
        ]
    }

    private static func tooltipRules(_ palette: LinuxPalette) -> [String] {
        let size = 11 * palette.style.textScale * CSSValue.opticalScale(palette.style.fonts.text)
        return [
            block(
                "tooltip label, .tooltip label",
                [
                    "font-family: \(CSSValue.fontFamily(palette.style.fonts.text));",
                    "font-size: \(CSSValue.pixels(size));",
                    "font-weight: 400;",
                    "color: \(CSSValue.hex(palette.text));",
                ]),
        ]
    }

    static func block(_ selector: String, _ lines: [String]) -> String {
        "\(selector) {\n" + lines.map { "  \($0)" }.joined(separator: "\n") + "\n}"
    }
}
