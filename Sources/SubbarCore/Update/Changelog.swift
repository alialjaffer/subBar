import Foundation

public enum Changelog {
    public static let page = "https://github.com/alialjaffer/subBar/blob/main/CHANGELOG.md"

    static func changes(in text: String, after installed: String?) -> [String] {
        var changes: [String] = []
        var version: String?
        for line in text.split(whereSeparator: \.isNewline) {
            if line.hasPrefix("## ") {
                let heading = line.dropFirst(3).trimmingCharacters(in: .whitespaces)
                if heading == installed || (installed == nil && version != nil) { break }
                version = heading.hasPrefix("v") ? heading : nil
            } else if version != nil, line.hasPrefix("- ") {
                changes.append(firstSentence(of: line.dropFirst(2)))
            }
        }
        return changes
    }

    private static func firstSentence(of text: Substring) -> String {
        let plain = text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
        guard let end = plain.range(of: ". ") else { return plain }
        return plain[..<end.lowerBound] + "."
    }
}
