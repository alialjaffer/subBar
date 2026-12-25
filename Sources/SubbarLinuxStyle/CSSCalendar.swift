import Foundation
import SubbarCore

enum CSSCalendar {
    static func rules(_ palette: LinuxPalette) -> [String] {
        var cell = [
            "background-color: transparent;",
            "background-image: none;",
            "border: none;",
            "border-radius: \(CSSValue.pixels(palette.corner(13)));",
            "min-width: 26px;",
            "min-height: 26px;",
            "padding: 0;",
            "color: \(CSSValue.hex(palette.text));",
            "box-shadow: none;",
        ]
        cell.append(contentsOf: CSSFonts.fontLines(
            family: palette.style.fonts.text, size: 13, weight: 500, scale: palette.style.textScale))
        let outside = CSSValue.rgba(palette.mutedText, 0.55)
        var badge = [
            "background-color: \(CSSValue.hex(palette.badge));",
            "background-image: none;",
            "border: none;",
            "border-radius: \(CSSValue.pixels(palette.corner(100)));",
            "min-width: 14px;",
            "min-height: 13px;",
            "padding: 0 3.5px;",
            "color: \(CSSValue.hex(palette.text));",
            "box-shadow: 0 0.5px 1.5px \(CSSValue.rgba(HexColor("#000000")!, 0.16));",
        ]
        badge.append(contentsOf: CSSFonts.fontLines(
            family: palette.style.fonts.text, size: 8.5, weight: 600, scale: palette.style.textScale))
        return [
            CSSFonts.block("button.day-cell, .day-cell", cell),
            CSSFonts.block(
                "button.day-cell:hover, .day-cell:hover",
                [
                    "background-color: \(CSSValue.hex(palette.control));",
                    "border: none;",
                ]),
            CSSFonts.block(
                "button.day-cell:active, .day-cell:active",
                ["background-color: \(CSSValue.hex(palette.control));", "border: none;"]),
            CSSFonts.block(
                "button.day-cell.today, .day-cell.today, button.day-cell.selected, .day-cell.selected",
                [
                    "background-color: \(CSSValue.hex(palette.accent));",
                    "color: \(CSSValue.hex(palette.accentText));",
                    "border: none;",
                ]),
            CSSFonts.block(
                "button.day-cell.today:hover, .day-cell.today:hover, button.day-cell.selected:hover, .day-cell.selected:hover",
                [
                    "background-color: \(CSSValue.hex(palette.accent));",
                    "color: \(CSSValue.hex(palette.accentText));",
                ]),
            CSSFonts.block(
                "button.day-cell.outside, .day-cell.outside",
                ["color: \(outside);"]),
            CSSFonts.block(
                "button.day-cell.outside:hover, .day-cell.outside:hover",
                ["color: \(CSSValue.hex(palette.text));"]),
            CSSFonts.block(
                "button.day-cell.drop-target, .day-cell.drop-target",
                [
                    "background-color: \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(10)));",
                    "border: none;",
                ]),
            CSSFonts.block(
                "button.day-cell:disabled, .day-cell:disabled, .day-cell.disabled",
                ["opacity: 0.3;"]),
            CSSFonts.block(
                "button.day-cell:focus-visible, .day-cell:focus-visible",
                [
                    "outline: 2px solid \(CSSValue.hex(palette.accent));",
                    "outline-offset: 1px;",
                ]),
            CSSFonts.block("button.day-badge, .day-badge", badge),
            CSSFonts.block(
                ".day-badge.inverted, .day-badge.today, .day-badge.selected",
                [
                    "background-color: \(CSSValue.hex(palette.accent));",
                    "color: \(CSSValue.hex(palette.accentText));",
                ]),
            CSSFonts.block(
                ".icon-label",
                [
                    "background-color: \(CSSValue.hex(palette.highlight));",
                    "color: \(CSSValue.hex(palette.highlightText));",
                    "border: 1px solid \(CSSValue.hex(palette.background));",
                    "border-radius: \(CSSValue.pixels(palette.corner(100)));",
                    "padding: 0 3px;",
                ] + CSSFonts.fontLines(
                    family: palette.style.fonts.text, size: 7.5, weight: 700, scale: palette.style.textScale)),
            CSSFonts.block("dragicon", ["background: none;", "border: none;", "box-shadow: none;"]),
            CSSFonts.block(
                ".drag-preview",
                [
                    "background-color: \(CSSValue.hex(palette.accent));",
                    "color: \(CSSValue.hex(palette.accentText));",
                    "border-radius: \(CSSValue.pixels(palette.corner(100)));",
                    "padding: 5px 10px;",
                ]),
            CSSFonts.block(".day-check, .day-badge .checkmark", ["color: \(CSSValue.hex(palette.good));"]),
        ]
    }
}
