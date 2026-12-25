import Foundation
import SubbarCore

enum CSSControls {
    static func rules(_ palette: LinuxPalette) -> [String] {
        var rules: [String] = []
        rules.append(contentsOf: baseRules(palette))
        rules.append(contentsOf: buttonRules(palette))
        rules.append(contentsOf: segmentedRules(palette))
        rules.append(contentsOf: fieldRules(palette))
        rules.append(contentsOf: switchRules(palette))
        rules.append(contentsOf: sliderRules(palette))
        rules.append(contentsOf: dropdownRules(palette))
        rules.append(contentsOf: chipRules(palette))
        rules.append(contentsOf: meterRules(palette))
        return rules
    }

    private static func textFont(_ palette: LinuxPalette, size: Double, weight: Int) -> [String] {
        CSSFonts.fontLines(
            family: palette.style.fonts.text, size: size, weight: weight, scale: palette.style.textScale)
    }

    private static func baseRules(_ palette: LinuxPalette) -> [String] {
        var lines = [
            "background-color: transparent;",
            "background-image: none;",
            "border: 1px solid transparent;",
            "border-radius: \(CSSValue.pixels(palette.buttonCorner));",
            "box-shadow: none;",
            "text-shadow: none;",
            "-gtk-icon-shadow: none;",
            "outline: none;",
            "color: \(CSSValue.hex(palette.text));",
        ]
        lines.append(contentsOf: textFont(palette, size: 13, weight: 400))
        return [
            CSSFonts.block("button, togglebutton", lines),
            CSSFonts.block(
                "button:hover, togglebutton:hover",
                ["background-color: \(CSSValue.hex(palette.control));", "border-color: transparent;"]),
            CSSFonts.block(
                "button:active, togglebutton:active",
                ["background-color: \(CSSValue.hex(CSSValue.blend(palette.control, palette.text, 0.1)));"]),
            CSSFonts.block(
                "button:checked, togglebutton:checked",
                [
                    "background-color: \(CSSValue.hex(palette.highlight));",
                    "color: \(CSSValue.hex(palette.highlightText));",
                ]),
            CSSFonts.block("button:disabled, togglebutton:disabled", ["opacity: 0.35;"]),
            CSSFonts.block(
                "button:focus-visible, togglebutton:focus-visible",
                [
                    "outline: 2px solid \(CSSValue.hex(palette.accent));",
                    "outline-offset: 1px;",
                ]),
            CSSFonts.block("button:backdrop, button:backdrop:hover", ["background-color: transparent;"]),
            CSSFonts.block(
                "button.button-plain, button.button-plain:hover, button.button-plain:active",
                ["background-color: transparent;", "border: none;", "min-width: 0;", "min-height: 0;", "padding: 0;"]),
            CSSFonts.block("button.button-plain:disabled", ["opacity: 0.55;"]),
        ]
    }

    private static func buttonRules(_ palette: LinuxPalette) -> [String] {
        var rules: [String] = []
        let accentHover = CSSValue.blend(palette.accent, palette.background, 0.12)
        let accentActive = CSSValue.blend(palette.accent, palette.background, 0.2)
        let controlHover = CSSValue.blend(palette.control, palette.text, 0.06)
        let controlActive = CSSValue.blend(palette.control, palette.text, 0.12)
        var primary = [
            "background-color: \(CSSValue.hex(palette.accent));",
            "background-image: none;",
            "border: none;",
            "border-radius: \(CSSValue.pixels(palette.buttonCorner));",
            "min-height: 30px;",
            "padding: 0 16px;",
            "color: \(CSSValue.hex(palette.accentText));",
            "box-shadow: none;",
        ]
        primary.append(contentsOf: textFont(palette, size: 13, weight: 600))
        rules.append(CSSFonts.block("button.button-primary, .button-primary", primary))
        rules.append(CSSFonts.block(
            "button.button-primary:hover, .button-primary:hover",
            ["background-color: \(CSSValue.hex(accentHover));", "border: none;"]))
        rules.append(CSSFonts.block(
            "button.button-primary:active, .button-primary:active",
            ["background-color: \(CSSValue.hex(accentActive));", "border: none;"]))
        rules.append(CSSFonts.block(
            "button.button-primary:disabled, .button-primary:disabled", ["opacity: 0.35;"]))

        var secondary = [
            "background-color: \(CSSValue.hex(palette.control));",
            "background-image: none;",
            "border: 1px solid \(CSSValue.hex(palette.border));",
            "border-radius: \(CSSValue.pixels(palette.buttonCorner));",
            "min-height: 30px;",
            "padding: 0 14px;",
            "color: \(CSSValue.hex(palette.text));",
            "box-shadow: none;",
        ]
        secondary.append(contentsOf: textFont(palette, size: 13, weight: 500))
        rules.append(CSSFonts.block("button.button-secondary, .button-secondary", secondary))
        rules.append(CSSFonts.block(
            "button.button-secondary:hover, .button-secondary:hover",
            [
                "background-color: \(CSSValue.hex(controlHover));",
                "border: 1px solid \(CSSValue.hex(palette.border));",
            ]))
        rules.append(CSSFonts.block(
            "button.button-secondary:active, .button-secondary:active",
            [
                "background-color: \(CSSValue.hex(controlActive));",
                "border: 1px solid \(CSSValue.hex(palette.border));",
            ]))
        rules.append(CSSFonts.block(
            "button.button-secondary:disabled, .button-secondary:disabled", ["opacity: 0.4;"]))
        rules.append(CSSFonts.block("button.button-secondary.busy:disabled", ["opacity: 1;"]))

        var danger = secondary
        danger.removeAll { $0.hasPrefix("color:") }
        danger.append("color: \(CSSValue.hex(palette.critical));")
        rules.append(CSSFonts.block("button.button-danger, .button-danger", danger))
        rules.append(CSSFonts.block(
            "button.button-danger:hover, .button-danger:hover",
            [
                "background-color: \(CSSValue.hex(controlHover));",
                "border: 1px solid \(CSSValue.hex(palette.border));",
                "color: \(CSSValue.hex(palette.critical));",
            ]))
        rules.append(CSSFonts.block(
            "button.button-danger:active, .button-danger:active",
            [
                "background-color: \(CSSValue.hex(controlActive));",
                "border: 1px solid \(CSSValue.hex(palette.border));",
                "color: \(CSSValue.hex(palette.critical));",
            ]))
        rules.append(CSSFonts.block(
            "button.button-danger:disabled, .button-danger:disabled", ["opacity: 0.4;"]))

        var pill = [
            "background-color: \(CSSValue.hex(palette.control));",
            "background-image: none;",
            "border: none;",
            "border-radius: \(CSSValue.pixels(palette.corner(100)));",
            "min-height: 24px;",
            "padding: 0 10px;",
            "color: \(CSSValue.hex(palette.secondaryText));",
            "box-shadow: none;",
        ]
        pill.append(contentsOf: textFont(palette, size: 11.5, weight: 500))
        rules.append(CSSFonts.block("button.button-pill, .button-pill", pill))
        rules.append(CSSFonts.block(
            "button.button-pill:disabled, .button-pill:disabled", ["opacity: 0.4;"]))

        rules.append(CSSFonts.block(
            "button.button-icon, .button-icon",
            [
                "background-color: transparent;",
                "background-image: none;",
                "border: none;",
                "border-radius: \(CSSValue.pixels(palette.corner(14)));",
                "min-width: 28px;",
                "min-height: 28px;",
                "padding: 0;",
                "color: \(CSSValue.hex(palette.secondaryText));",
                "box-shadow: none;",
            ]))
        rules.append(CSSFonts.block(
            "button.button-icon:hover, .button-icon:hover",
            [
                "background-color: \(CSSValue.hex(palette.control));",
                "color: \(CSSValue.hex(palette.text));",
                "border: none;",
            ]))
        rules.append(CSSFonts.block(
            "button.button-icon:active, .button-icon:active",
            [
                "background-color: \(CSSValue.hex(controlActive));",
                "color: \(CSSValue.hex(palette.text));",
                "border: none;",
            ]))
        rules.append(CSSFonts.block(
            "button.button-icon:checked, .button-icon:checked",
            [
                "background-color: \(CSSValue.hex(palette.highlight));",
                "color: \(CSSValue.hex(palette.highlightText));",
            ]))
        rules.append(CSSFonts.block(
            "button.button-icon:disabled, .button-icon:disabled", ["opacity: 0.35;"]))

        rules.append(CSSFonts.block(
            ".theme-swatch",
            [
                "background-color: transparent;",
                "background-image: none;",
                "border: none;",
                "border-radius: \(CSSValue.pixels(palette.corner(14)));",
                "padding: 6px;",
                "box-shadow: none;",
            ]))
        rules.append(CSSFonts.block(
            ".theme-swatch:hover, .theme-swatch.selected",
            ["background-color: \(CSSValue.hex(palette.control));"]))
        rules.append(CSSFonts.block(
            ".theme-preview",
            [
                "background-color: \(CSSValue.hex(palette.card));",
                "border: 1px solid \(CSSValue.hex(palette.border));",
                "border-radius: \(CSSValue.pixels(palette.corner(10)));",
                "box-shadow: none;",
            ]))
        rules.append(CSSFonts.block(
            ".theme-preview.selected",
            [
                "border: 2px solid \(CSSValue.hex(palette.accent));",
            ]))
        return rules
    }

    private static func segmentedRules(_ palette: LinuxPalette) -> [String] {
        var button = [
            "background-color: transparent;",
            "background-image: none;",
            "border: none;",
            "border-radius: \(CSSValue.pixels(palette.corner(8)));",
            "min-height: 28px;",
            "padding: 0 8px;",
            "color: \(CSSValue.hex(palette.secondaryText));",
            "box-shadow: none;",
        ]
        button.append(contentsOf: textFont(palette, size: 12, weight: 500))
        return [
            CSSFonts.block(
                ".segmented",
                [
                    "background-color: \(CSSValue.hex(palette.control));",
                    "background-image: none;",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(11)));",
                    "padding: 3px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(".segmented button, .segmented togglebutton", button),
            CSSFonts.block(
                ".segmented button:hover, .segmented togglebutton:hover",
                ["background-color: transparent;", "color: \(CSSValue.hex(palette.text));"]),
            CSSFonts.block(
                ".segmented button:active, .segmented togglebutton:active",
                ["background-color: transparent;"]),
            CSSFonts.block(
                ".segmented button:checked, .segmented button.selected, .segmented togglebutton:checked",
                [
                    "background-color: \(CSSValue.hex(palette.highlight));",
                    "color: \(CSSValue.hex(palette.highlightText));",
                    "border: none;",
                ]),
            CSSFonts.block(
                ".segmented button:disabled, .segmented togglebutton:disabled",
                ["opacity: 0.4;"]),
        ]
    }

    private static func fieldRules(_ palette: LinuxPalette) -> [String] {
        var entry = [
            "background-color: \(CSSValue.hex(palette.control));",
            "background-image: none;",
            "border: 1px solid \(CSSValue.hex(palette.border));",
            "border-radius: \(CSSValue.pixels(palette.corner(9)));",
            "min-height: 28px;",
            "padding: 0 11px;",
            "color: \(CSSValue.hex(palette.text));",
            "box-shadow: none;",
            "outline: none;",
            "caret-color: \(CSSValue.hex(palette.accent));",
        ]
        entry.append(contentsOf: textFont(palette, size: 13, weight: 400))
        return [
            CSSFonts.block("entry", entry),
            CSSFonts.block(
                "entry:focus, entry:focus-within",
                [
                    "border-color: \(CSSValue.hex(palette.accent));",
                    "border-width: 1.5px;",
                    "box-shadow: none;",
                    "outline: none;",
                ]),
            CSSFonts.block(
                "entry selection",
                [
                    "background-color: \(CSSValue.hex(palette.accent));",
                    "color: \(CSSValue.hex(palette.accentText));",
                ]),
            CSSFonts.block("entry placeholder", ["color: \(CSSValue.hex(palette.mutedText));"]),
            CSSFonts.block("entry:disabled", ["opacity: 0.45;"]),
            CSSFonts.block(
                "entry.error, entry.field.error",
                ["border-color: \(CSSValue.hex(palette.critical));"]),
            CSSFonts.block("entry.field-large", ["min-height: 32px;"]),
            CSSFonts.block(
                "entry.search, entry.field-search",
                [
                    "background-color: \(CSSValue.hex(palette.control));",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(9)));",
                ]),
        ]
    }

    private static func switchRules(_ palette: LinuxPalette) -> [String] {
        [
            CSSFonts.block(
                "switch, .switch",
                [
                    "background-color: \(CSSValue.hex(palette.control));",
                    "background-image: none;",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(12)));",
                    "min-width: 38px;",
                    "min-height: 22px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "switch:hover, .switch:hover",
                [
                    "background-color: \(CSSValue.hex(CSSValue.blend(palette.control, palette.text, 0.05)));",
                    "border-color: \(CSSValue.hex(palette.border));",
                ]),
            CSSFonts.block(
                "switch:checked, .switch:checked",
                [
                    "background-color: \(CSSValue.hex(palette.highlight));",
                    "border-color: \(CSSValue.hex(palette.highlight));",
                ]),
            CSSFonts.block(
                "switch slider, .switch slider",
                [
                    "background-color: \(CSSValue.hex(palette.secondaryText));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(palette.corner(9)));",
                    "min-width: 16px;",
                    "min-height: 16px;",
                    "margin: 3px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "switch:checked slider, .switch:checked slider",
                ["background-color: \(CSSValue.hex(palette.highlightText));", "border: none;"]),
            CSSFonts.block(
                "switch:disabled, .switch:disabled", ["opacity: 0.45;"]),
        ]
    }

    private static func sliderRules(_ palette: LinuxPalette) -> [String] {
        [
            CSSFonts.block(
                "scale, scale.slider",
                [
                    "background-color: transparent;",
                    "border: none;",
                    "box-shadow: none;",
                    "padding: 0;",
                    "min-height: 18px;",
                    "min-width: 18px;",
                ]),
            CSSFonts.block(
                "scale > trough, scale.slider > trough, .slider > trough",
                [
                    "background-color: \(CSSValue.hex(palette.control));",
                    "background-image: none;",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                    "border-radius: \(CSSValue.pixels(palette.corner(100)));",
                    "min-height: 6px;",
                    "margin: 0;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "scale > trough > highlight, scale > trough > fill, scale.slider > trough > highlight, .slider > trough > highlight",
                [
                    "background-color: \(CSSValue.hex(palette.highlight));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(palette.corner(100)));",
                    "min-height: 6px;",
                    "margin: 0;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "scale > trough > slider, scale.slider > trough > slider, .slider > trough > slider",
                [
                    "background-color: \(CSSValue.hex(palette.accent));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(palette.corner(100)));",
                    "min-width: 16px;",
                    "min-height: 16px;",
                    "margin: -5px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                "scale > trough > slider:hover, scale.slider > trough > slider:hover, .slider > trough > slider:hover",
                ["background-color: \(CSSValue.hex(CSSValue.blend(palette.accent, palette.text, 0.08)));"]),
            CSSFonts.block(
                "scale > trough > slider:active, .slider > trough > slider:active",
                ["background-color: \(CSSValue.hex(CSSValue.blend(palette.accent, palette.text, 0.16)));"]),
            CSSFonts.block("scale:disabled, .slider:disabled", ["opacity: 0.45;"]),
            CSSFonts.block(
                "scale > marks > mark > indicator",
                [
                    "background-color: \(CSSValue.hex(palette.border));",
                    "border: none;",
                    "min-width: 1px;",
                    "min-height: 3px;",
                ]),
        ]
    }

    private static func dropdownRules(_ palette: LinuxPalette) -> [String] {
        var button = [
            "background-color: \(CSSValue.hex(palette.control));",
            "background-image: none;",
            "border: 1px solid \(CSSValue.hex(palette.border));",
            "border-radius: \(CSSValue.pixels(palette.corner(9)));",
            "min-height: 34px;",
            "padding: 0 11px;",
            "color: \(CSSValue.hex(palette.text));",
            "box-shadow: none;",
        ]
        button.append(contentsOf: textFont(palette, size: 13, weight: 500))
        return [
            CSSFonts.block(
                "dropdown",
                [
                    "background-color: transparent;",
                    "background-image: none;",
                    "border: none;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block("dropdown > button, dropdown button, menubutton > button, button.dropdown-button, .dropdown-button", button),
            CSSFonts.block(
                "dropdown > button:hover, dropdown button:hover, menubutton > button:hover, button.dropdown-button:hover, .dropdown-button:hover",
                [
                    "background-color: \(CSSValue.hex(CSSValue.blend(palette.control, palette.text, 0.05)));",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                ]),
            CSSFonts.block(
                "dropdown > button:active, button.dropdown-button:active, .dropdown-button:active",
                [
                    "background-color: \(CSSValue.hex(CSSValue.blend(palette.control, palette.text, 0.1)));",
                    "border: 1px solid \(CSSValue.hex(palette.border));",
                ]),
            CSSFonts.block(
                "dropdown > button:focus, button.dropdown-button.open, .dropdown-button.open",
                ["border: 1px solid \(CSSValue.hex(palette.accent));"]),
            CSSFonts.block(
                "dropdown arrow, menubutton arrow, button.dropdown-button arrow, .dropdown-button arrow",
                ["color: \(CSSValue.hex(palette.secondaryText));", "-gtk-icon-transform: none;"]),
            CSSFonts.block(
                "dropdown.sort-menu > button, dropdown.sort-menu > button:hover, dropdown.sort-menu > button:active",
                [
                    "border: none;",
                    "border-radius: \(CSSValue.pixels(palette.corner(100)));",
                    "min-height: 24px;",
                    "padding: 0 10px;",
                    "color: \(CSSValue.hex(palette.secondaryText));",
                ] + textFont(palette, size: 11.5, weight: 500)),
            CSSFonts.block(
                "dropdown:disabled, button.dropdown-button:disabled, .dropdown-button:disabled",
                ["opacity: 0.4;"]),
        ]
    }

    private static func chipRules(_ palette: LinuxPalette) -> [String] {
        var chip = [
            "background-color: \(CSSValue.hex(palette.control));",
            "background-image: none;",
            "border: none;",
            "border-radius: \(CSSValue.pixels(palette.corner(100)));",
            "min-height: 26px;",
            "padding: 0 10px;",
            "color: \(CSSValue.hex(palette.secondaryText));",
            "box-shadow: none;",
        ]
        chip.append(contentsOf: textFont(palette, size: 11.5, weight: 500))
        return [
            CSSFonts.block("button.chip, .chip", chip),
            CSSFonts.block(
                "button.chip:hover, .chip:hover",
                [
                    "background-color: \(CSSValue.hex(CSSValue.blend(palette.control, palette.text, 0.06)));",
                    "color: \(CSSValue.hex(palette.text));",
                    "border: none;",
                ]),
            CSSFonts.block(
                "button.chip.selected, button.chip:checked, .chip.selected, .chip:checked",
                [
                    "background-color: \(CSSValue.hex(palette.highlight));",
                    "color: \(CSSValue.hex(palette.highlightText));",
                    "border: none;",
                ]),
            CSSFonts.block(
                "button.chip:active, .chip:active",
                [
                    "background-color: \(CSSValue.hex(CSSValue.blend(palette.control, palette.text, 0.12)));",
                    "border: none;",
                ]),
            CSSFonts.block("button.chip:disabled, .chip:disabled", ["opacity: 0.4;"]),
        ]
    }

    private static func meterRules(_ palette: LinuxPalette) -> [String] {
        let radius = CSSValue.pixels(palette.corner(100))
        return [
            CSSFonts.block(
                ".meter-trough, progressbar.meter trough",
                [
                    "background-color: \(CSSValue.hex(palette.meterTrough));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(radius);",
                    "min-height: 5px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(
                ".meter-fill, .meter-good, progressbar.meter progress",
                [
                    "background-color: \(CSSValue.hex(palette.good));",
                    "background-image: none;",
                    "border: none;",
                    "border-radius: \(radius);",
                    "min-height: 5px;",
                    "box-shadow: none;",
                ]),
            CSSFonts.block(".meter-fill.good, .meter-good", ["background-color: \(CSSValue.hex(palette.good));"]),
            CSSFonts.block(
                ".meter-fill.warning, .meter-warning, progressbar.meter.warning progress",
                ["background-color: \(CSSValue.hex(palette.warning));"]),
            CSSFonts.block(
                ".meter-fill.critical, .meter-critical, progressbar.meter.critical progress",
                ["background-color: \(CSSValue.hex(palette.critical));"]),
        ]
    }
}
