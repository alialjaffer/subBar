import SubbarLinuxStyle

public enum TileStyle {
    static let colors = ["#5B6CFF", "#E8597A", "#1E9E7A", "#D9822B", "#8A5BD6", "#2F8FCE"]

    public static func colorIndex(for name: String) -> Int {
        name.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % colors.count }
    }

    public static func initial(for name: String) -> String {
        String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
    }

    public static func rules(for palette: LinuxPalette) -> String {
        var lines = colors.enumerated().map { index, color in
            ".tile-color-\(index) { background-color: \(color); color: #FFFFFF; }"
        }
        lines.append(".tile-themed { background-color: \(palette.control.text); color: \(palette.accent.text); }")
        lines.append(".icon-tile { border-radius: 7px; overflow: hidden; }")
        return lines.joined(separator: "\n")
    }
}
