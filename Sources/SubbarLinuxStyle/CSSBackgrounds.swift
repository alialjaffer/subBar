import Foundation
import SubbarCore

enum CSSBackgrounds {
    static func rules(_ palette: LinuxPalette, picturePath: String?) -> [String] {
        var rules = windowRules(palette, picturePath: picturePath)
        rules.append(contentsOf: panelRules(palette))
        rules.append(contentsOf: popoverRules(palette))
        rules.append(contentsOf: listRules(palette))
        return rules
    }

    private static func windowRules(_ palette: LinuxPalette, picturePath: String?) -> [String] {
        let textSize = 13 * palette.style.textScale * CSSValue.opticalScale(palette.style.fonts.text)
        var rules = [
            CSSFonts.block(
                "window.subbar-window",
                [
                    "background-color: \(CSSValue.hex(palette.background));",
                    "background-image: none;",
                    "color: \(CSSValue.hex(palette.text));",
                    "font-family: \(CSSValue.fontFamily(palette.style.fonts.text));",
                    "font-size: \(CSSValue.pixels(textSize));",
                    "border: none;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block("window.subbar-window .subbar-root", ["background-color: transparent;"]),
            CSSFonts.block("window.subbar-window.backdrop-none", ["background-image: none;", "background-size: auto;"]),
        ]
        rules.append(backdropGradient(palette))
        rules.append(backdropWash(palette))
        rules.append(backdropPicture(palette, picturePath: picturePath))
        return rules
    }

    private static func backdropGradient(_ palette: LinuxPalette) -> String {
        var colors = palette.washes
        if colors.count == 1 { colors.append(colors[0]) }
        let stops = colors.map { CSSValue.hex($0) }.joined(separator: ", ")
        return CSSFonts.block(
            "window.subbar-window.backdrop-gradient",
            ["background-image: linear-gradient(to bottom right, \(stops));", "background-size: auto;"])
    }

    private static func backdropWash(_ palette: LinuxPalette) -> String {
        let centers: [(Double, Double, Double)] = [
            (95, 0, 95), (0, 28, 100), (100, 72, 100), (10, 105, 80),
        ]
        let high = palette.isLight ? 0.6 : 0.22
        let low = palette.isLight ? 0.28 : 0.1
        let gradients = centers.enumerated().map { index, center in
            let color = palette.washes[index % palette.washes.count]
            let first = CSSValue.rgba(color, high)
            let second = CSSValue.rgba(color, low)
            let clear = CSSValue.rgba(color, 0)
            return "radial-gradient(\(CSSValue.number(center.2))% at \(CSSValue.number(center.0))% \(CSSValue.number(center.1))%, \(first), \(second), \(clear))"
        }
        let layers = gradients.joined(separator: ", ")
        return CSSFonts.block(
            "window.subbar-window.backdrop-wash",
            ["background-image: \(layers);", "background-size: auto;"])
    }

    private static func backdropPicture(_ palette: LinuxPalette, picturePath: String?) -> String {
        let fade = CSSValue.rgba(palette.background, palette.style.pictureFade)
        guard let picturePath, !picturePath.isEmpty else {
            return CSSFonts.block(
                "window.subbar-window.backdrop-picture",
                [
                    "background-image: linear-gradient(\(fade), \(fade));",
                    "background-size: 100% 100%;",
                    "background-position: center;",
                    "background-repeat: no-repeat;",
                ])
        }
        let url = CSSValue.quote(fileURL(picturePath))
        return CSSFonts.block(
            "window.subbar-window.backdrop-picture",
            [
                "background-image: linear-gradient(\(fade), \(fade)), url(\(url));",
                "background-size: 100% 100%, cover;",
                "background-position: center, center;",
                "background-repeat: no-repeat, no-repeat;",
            ])
    }

    private static func fileURL(_ path: String) -> String {
        if path.hasPrefix("file://") { return path }
        return URL(fileURLWithPath: path).absoluteString
    }

    private static func panelRules(_ palette: LinuxPalette) -> [String] {
        let cardCorner = palette.corner(18)
        let shadow = CSSValue.rgba(palette.shadow, 0.1)
        let popShadow = CSSValue.rgba(palette.shadow, 0.12)
        return [
            CSSFonts.block(
                ".side-panel",
                [
                    "background-color: \(CSSValue.hex(palette.card));",
                    "border-right: 1px solid \(CSSValue.hex(palette.border));",
                    "color: \(CSSValue.hex(palette.text));",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                ".card",
                [
                    "background-color: \(CSSValue.hex(palette.card));",
                    "background-image: none;",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(cardCorner));",
                    "color: \(CSSValue.hex(palette.text));",
                    "box-shadow: 0 6px 12px \(shadow);",
                ]),
            CSSFonts.block(
                ".card-edge-1, .card-edge-2",
                [
                    "background-color: \(CSSValue.hex(palette.cardEdge));",
                    "background-image: none;",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(cardCorner));",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                ".panel-divider, .divider",
                [
                    "background-color: \(CSSValue.hex(palette.border));",
                    "min-width: 1px;",
                    "min-height: 1px;",
                    "border: none;",
                ]),
            CSSFonts.block(
                ".calendar-popover",
                [
                    "background-color: \(CSSValue.hex(palette.card));",
                    "background-image: none;",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(11)));",
                    "color: \(CSSValue.hex(palette.text));",
                    "padding: 10px;",
                    "box-shadow: 0 8px 22px \(popShadow);",
                ]),
            CSSFonts.block(".calendar-month-label", ["color: \(CSSValue.hex(palette.text));"]),
            CSSFonts.block(
                ".calendar-month-button",
                [
                    "background-color: \(CSSValue.hex(palette.control));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(palette.corner(8)));",
                    "min-height: 28px;",
                    "padding: 0 9px;",
                    "color: \(CSSValue.hex(palette.text));",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                ".calendar-month-button:hover, .calendar-month-button:active",
                [
                    "background-color: \(CSSValue.hex(CSSValue.blend(palette.control, palette.text, 0.07)));",
                    "border: none;",
                ]),
        ]
    }

    private static func popoverRules(_ palette: LinuxPalette) -> [String] {
        let shadow = CSSValue.rgba(palette.shadow, 0.18)
        let rowCorner = palette.corner(7)
        return [
            CSSFonts.block(
                "popover",
                [
                    "background-color: transparent;",
                    "background-image: none;",
                    "border: none;",
                    "box-shadow: none;",
                    "padding: 0;",
                ]),
            CSSFonts.block(
                "popover > contents, .popover",
                [
                    "background-color: \(CSSValue.hex(palette.card));",
                    "background-image: none;",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(12)));",
                    "color: \(CSSValue.hex(palette.text));",
                    "padding: 8px;",
                    "box-shadow: 0 10px 28px \(shadow);",
                ]),
            CSSFonts.block(
                "popover > arrow",
                [
                    "background-color: \(CSSValue.hex(palette.card));",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                ]),
            CSSFonts.block(
                "popover modelbutton, popover menuitem, .popover-row",
                [
                    "background-color: transparent;",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(rowCorner));",
                    "min-height: 28px;",
                    "padding: 0 8px;",
                    "color: \(CSSValue.hex(palette.text));",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "popover modelbutton:hover, popover menuitem:hover, .popover-row:hover",
                ["background-color: \(CSSValue.hex(palette.control));"]),
            CSSFonts.block(
                "popover modelbutton:selected, popover modelbutton:checked, .popover-row.selected",
                [
                    "background-color: \(CSSValue.hex(palette.highlight));",
                    "color: \(CSSValue.hex(palette.highlightText));",
                ]),
            CSSFonts.block(
                "popover modelbutton:disabled, .popover-row:disabled",
                ["opacity: 0.4;"]),
            CSSFonts.block(
                "tooltip, tooltip.background, .tooltip",
                [
                    "background-color: \(CSSValue.hex(palette.card));",
                    "background-image: none;",
                    "color: \(CSSValue.hex(palette.text));",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(8)));",
                    "padding: 6px 8px;",
                    "box-shadow: 0 4px 12px \(CSSValue.rgba(palette.shadow, 0.18));",
                ]),
            CSSFonts.block(
                "scrollbar",
                [
                    "background-color: transparent;",
                    "background-image: none;",
                    "border: none;",
                    "box-shadow: none;",
                    "padding: 0;",
                ]),
            CSSFonts.block(
                "scrollbar trough",
                [
                    "background-color: transparent;",
                    "border: none;",
                    "min-width: 6px;",
                    "min-height: 6px;",
                ]),
            CSSFonts.block(
                "scrollbar slider",
                [
                    "background-color: \(CSSValue.rgba(palette.mutedText, 0.5));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(palette.corner(100)));",
                    "min-width: 6px;",
                    "min-height: 6px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "scrollbar slider:hover",
                ["background-color: \(CSSValue.rgba(palette.mutedText, 0.75));"]),
            CSSFonts.block(
                "scrollbar slider:active",
                ["background-color: \(CSSValue.rgba(palette.mutedText, 0.9));"]),
            CSSFonts.block("scrollbar.vertical", ["min-width: 10px;"]),
            CSSFonts.block("scrollbar.horizontal", ["min-height: 10px;"]),
            CSSFonts.block("scrollbar.vertical slider", ["min-height: 30px;"]),
            CSSFonts.block("scrollbar.horizontal slider", ["min-width: 30px;"]),
        ]
    }

    private static func listRules(_ palette: LinuxPalette) -> [String] {
        let corner = CSSValue.pixels(palette.corner(10))
        return [
            CSSFonts.block(
                "listbox, list",
                [
                    "background-color: transparent;",
                    "background-image: none;",
                    "border: none;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "listbox > row, list > row",
                [
                    "background-color: transparent;",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(corner);",
                    "padding: 0;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "listbox > row:hover, list > row:hover",
                ["background-color: \(CSSValue.hex(palette.control));"]),
            CSSFonts.block(
                "listbox > row:selected, list > row:selected",
                ["background-color: \(CSSValue.hex(palette.control));"]),
            CSSFonts.block(
                ".list-row",
                [
                    "background-color: transparent;",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(corner);",
                    "min-height: 42px;",
                    "padding: 0 8px;",
                    "color: \(CSSValue.hex(palette.text));",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                ".list-row:hover, .list-row:active",
                ["background-color: \(CSSValue.hex(palette.control));", "border: none;"]),
            CSSFonts.block(
                ".list-row.selected, .list-row:selected, .list-row:checked",
                ["background-color: \(CSSValue.hex(palette.control));"]),
            CSSFonts.block(
                ".list-row:disabled, .list-row.disabled",
                ["opacity: 0.4;"]),
            CSSFonts.block(
                ".banner",
                [
                    "background-color: \(CSSValue.hex(palette.control));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(palette.corner(10)));",
                    "color: \(CSSValue.hex(palette.text));",
                    "padding: 10px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(".banner-icon", ["color: \(CSSValue.hex(palette.warning));"]),
            CSSFonts.block(".banner-dismiss", ["color: \(CSSValue.hex(palette.secondaryText));"]),
        ]
    }
}
