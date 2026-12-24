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
        try file(Data(json.utf8))
    }

    private func file(_ data: Data) throws -> URL {
        let file = folder.appending(path: "upload.json")
        try data.write(to: file)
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

    @Test func lowLimitsAreReadableInEveryStockTheme() {
        for theme in library.themes() {
            for colors in [Theme.Appearance.light, .dark].map(theme.colors) {
                for color in [colors.readable(colors.warning), colors.readable(colors.critical)] {
                    #expect(color.contrast(with: colors.background) >= 4.5 && color.contrast(with: colors.control) >= 3)
                }
            }
        }
    }

    @Test func addedThemesAreStoredAndRemoved() throws {
        let first = try library.add(from: nord(replacing: "\"Nord\"", with: "\"My: Theme!\""))
        #expect(first.id == "custom/my-theme")
        #expect(try library.add(from: nord(replacing: "\"Nord\"", with: "\"My: Theme!\"")) == first)
        #expect(library.themes().filter { $0.origin == .custom } == [first])
        try library.remove(first)
        #expect(library.themes().allSatisfy { $0.origin == .stock })
    }

    @Test func aThemeFromAFriendNeverReplacesYours() throws {
        let mine = try library.add(from: nord())
        var draft = ThemeDraft(editing: mine)
        draft.content.style.radius = 3
        draft.content.picture = Data([1, 2, 3])
        let shared = folder.appending(path: "shared.json")
        try library.export(draft.theme, to: shared)
        let theirs = try library.add(from: shared)
        #expect(theirs.name == "Nord 2")
        #expect(theirs.content.isSameLook(as: draft.content))
        #expect(try library.add(from: shared) == theirs)
        #expect(Set(library.themes().filter { $0.origin == .custom }) == [mine, theirs])
    }

    @Test func everyStockThemeCanBeShared() throws {
        for theme in library.themes() {
            let file = folder.appending(path: "export.json")
            try library.export(theme, to: file)
            #expect(try library.add(from: file).content == theme.content)
        }
    }

    @Test func aNameCannotEscapeTheThemesFolder() throws {
        let theme = try library.add(from: nord(replacing: "\"Nord\"", with: "\"../../evil\""))
        #expect(theme.id == "custom/evil")
    }

    @Test func stylesFillInAndStayInRange() throws {
        let theme = try library.add(from: nord(
            replacing: "\"name\"", with: "\"style\": {\"radius\": 900, \"fonts\": {\"titles\": \"Futura\"}}, \"name\""))
        #expect(theme.style.radius == ThemeStyle.radiusRange.upperBound)
        #expect(theme.style.fonts.titles == "Futura")
        #expect(theme.style.fonts.text == ThemeStyle.Fonts.system)
        #expect(theme.style.rings == .metal)
        #expect(theme.style.limits == .strip)
        #expect(theme.style.iconRoundness == 0.23)
    }

    @Test func editingAStockThemeMakesACopyAndEditingACopyKeepsIt() throws {
        let stock = try #require(library.themes().first { $0.id == "stock/nord" })
        var draft = ThemeDraft(editing: stock)
        #expect(draft.content.name == "My Nord")
        #expect(draft[.dark]?.washes?.count == 4)
        draft[.dark]?.accent = try #require(HexColor("#123456"))
        draft.content.picture = Data([1, 2, 3])
        let saved = try library.save(draft)
        #expect(try library.save(ThemeDraft(editing: stock)).id == "custom/my-nord-2")

        var second = ThemeDraft(editing: saved)
        second.content.name = "Renamed"
        #expect(try library.save(second).id == saved.id)
        let loaded = try #require(library.themes().first { $0.id == saved.id })
        #expect(loaded.name == "Renamed")
        #expect(loaded.colors(for: .dark).accent.text == "#123456")
        #expect(loaded.content.picture == Data([1, 2, 3]))
        second.content.name = "  "
        #expect(throws: ThemeError.badName) { try library.save(second) }
    }

    @Test func colorsSurviveTheHueConversion() throws {
        for text in ["#000000", "#FFFFFF", "#808080", "#FF0000", "#12AB34", "#7E3FF2", "#F4ACB7"] {
            let color = try #require(HexColor(text))
            let hsb = color.hsb
            #expect(HexColor(hue: hsb.hue, saturation: hsb.saturation, brightness: hsb.brightness).text == text)
        }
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
        #expect(error(try nord(replacing: "\"name\"", with: "\"style\": {\"rings\": \"wavy\"}, \"name\"")) == .badStyle("style.rings"))
        #expect(error(try file(Data(repeating: 0x20, count: 5_000_000))) == .tooLarge)
        #expect(library.themes().allSatisfy { $0.origin == .stock })
    }
}
