import SubbarCore

enum ThemeFontFamilies {
    static var all: [String] {
        ThemeStyle.Fonts.builtIn + SystemFonts.installed.filter { !ThemeStyle.Fonts.builtIn.contains($0) }
    }

    static func filtered(_ families: [String], query: String) -> [String] {
        query.isEmpty ? families : families.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    static func markup(for family: String) -> String {
        let escaped = family
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
        return "<span font_family=\"\(escaped)\">\(escaped)</span>"
    }
}
