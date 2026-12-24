import SubbarCore

public enum ThemeAppearance {
    public static func resolve(forced: Theme.Appearance?, prefersDark: Bool) -> Theme.Appearance {
        forced ?? (prefersDark ? .dark : .light)
    }
}
