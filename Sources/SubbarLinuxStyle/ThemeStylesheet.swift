import Foundation
import SubbarCore

public enum ThemeStylesheet {
    public static func css(for theme: Theme, appearance: Theme.Appearance, picturePath: String? = nil) -> String {
        css(for: LinuxPalette(theme: theme, appearance: appearance), picturePath: picturePath)
    }

    public static func css(for palette: LinuxPalette, picturePath: String? = nil) -> String {
        var rules: [String] = []
        rules.append(contentsOf: CSSBackgrounds.rules(palette, picturePath: picturePath))
        rules.append(contentsOf: CSSFonts.rules(palette))
        rules.append(contentsOf: CSSControls.rules(palette))
        rules.append(contentsOf: CSSCalendar.rules(palette))
        return rules.joined(separator: "\n\n") + "\n"
    }
}
