import SubbarLinuxStyle

public enum SharedStyle {
    public static func css(for palette: LinuxPalette, picturePath: String? = nil) -> String {
        ThemeStylesheet.css(for: palette, picturePath: picturePath) + "\n" + TileStyle.rules(for: palette)
            + "\n" + ThemeControlsCSS.rules
    }
}
