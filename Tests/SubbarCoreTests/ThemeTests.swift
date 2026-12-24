import Foundation
import Testing
@testable import SubbarCore

private let stockFolder = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "Resources/Themes")

@Suite final class ThemeTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private var library: ThemeLibrary {
        ThemeLibrary(stockFolder: stockFolder, customFolder: folder.appending(path: "Themes"))
    }

    init() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    private func file(_ json: String) throws -> URL {
        let file = folder.appending(path: "upload.json")
        try Data(json.utf8).write(to: file)
        return file
    }

    private func nord(replacing old: String = "", with new: String = "") throws -> URL {
        let text = try String(contentsOf: stockFolder.appending(path: "nord.json"), encoding: .utf8)
        return try file(old.isEmpty ? text : text.replacingOccurrences(of: old, with: new))
    }

    @Test func everyStockThemeLoads() throws {
        let files = try FileManager.default.contentsOfDirectory(atPath: stockFolder.path).filter { $0.hasSuffix(".json") }
        #expect(library.themes().count == files.count)
        #expect(library.themes().contains { $0.id == "stock/subbar" && $0.onlyAppearance == nil })
    }

    @Test func stockThemesAreReadable() {
        for theme in library.themes() {
            for appearance in [Theme.Appearance.light, .dark] {
                let colors = theme.colors(for: appearance)
                func check(_ front: KeyPath<ThemeColors, HexColor>, _ back: KeyPath<ThemeColors, HexColor>, _ minimum: Double) {
                    let ratio = colors[keyPath: front].contrast(with: colors[keyPath: back])
                    #expect(ratio >= minimum, "\(theme.name) \(appearance): \(front) on \(back) is \(ratio)")
                }
                for surface in [\ThemeColors.background, \.card, \.control, \.badge] { check(\.text, surface, 4.5) }
                for surface in [\ThemeColors.background, \.card, \.control] { check(\.secondaryText, surface, 3) }
                for surface in [\ThemeColors.background, \.card] { check(\.mutedText, surface, 2.4) }
                check(\.accentText, \.accent, 4.5)
                if let highlight = colors.highlight, let text = colors.highlightText {
                    #expect(text.contrast(with: highlight) >= 4.5, "\(theme.name) \(appearance): highlight")
                }
                check(\.critical, \.background, 3)
                check(\.accent, \.control, 2.4)
            }
        }
    }

    @Test func addedThemesAreStoredReplacedAndRemoved() throws {
        let first = try library.add(from: nord(replacing: "\"Nord\"", with: "\"My: Theme!\""))
        #expect(first.id == "custom/my-theme")
        _ = try library.add(from: nord(replacing: "\"Nord\"", with: "\"My Theme\""))
        let custom = library.themes().filter { $0.origin == .custom }
        #expect(custom.map(\.name) == ["My Theme"])
        try library.remove(custom[0])
        #expect(library.themes().allSatisfy { $0.origin == .stock })
    }

    @Test func aNameCannotEscapeTheThemesFolder() throws {
        let theme = try library.add(from: nord(replacing: "\"Nord\"", with: "\"../../evil\""))
        #expect(theme.id == "custom/evil")
    }

    @Test func mistakesAreExplained() throws {
        func error(_ file: URL) -> ThemeError? {
            do { _ = try library.add(from: file) } catch { return error as? ThemeError }
            return nil
        }
        #expect(error(try file("nope")) == .notATheme)
        #expect(error(try file(#"{"name": "A"}"#)) == .noColors)
        #expect(error(try file(#"{"name": " ", "dark": null}"#)) == .badName)
        #expect(error(try nord(replacing: "\"accent\"", with: "\"acent\"")) == .missing("light.accent"))
        #expect(error(try nord(replacing: "#2E3440", with: "blue")) == .badColor("light.text", value: "blue"))
        #expect(error(try nord(replacing: "\"name\"", with: "\"style\": {\"corners\": \"wavy\"}, \"name\"")) == .badStyle("style.corners"))
        #expect(error(try file(String(repeating: " ", count: 70_000))) == .tooLarge)
        #expect(library.themes().allSatisfy { $0.origin == .stock })
    }
}
