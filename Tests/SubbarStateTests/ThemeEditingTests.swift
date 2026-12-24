import Foundation
import SubbarCore
import Testing
@testable import SubbarState

@MainActor @Suite struct ThemeEditingTests {
    private func stock(_ name: String) -> Theme {
        ThemeLibrary(stockFolder: stockThemes, customFolder: scratchFolder()).themes().first { $0.name == name }!
    }

    @Test func everyRoleReadsWhatItWrites() throws {
        var colors = try #require(stock("Nord").content.light)
        let marker = try #require(HexColor("#123456"))
        for role in ThemeColorRole.allCases {
            role.write(marker, &colors)
            #expect(role.read(colors) == marker, "\(role)")
        }
    }

    @Test func selectionFallsBackToTheMainButtonUntilItIsSet() throws {
        var colors = try #require(stock("Nord").content.light)
        colors.highlight = nil
        colors.highlightText = nil
        #expect(ThemeColorRole.highlight.read(colors) == colors.accent)
        #expect(ThemeColorRole.highlightText.read(colors) == colors.accentText)
    }

    @Test func rolesHaveTheWordsOfTheSwiftUIEditor() {
        #expect(ThemeColorRole.cardEdge.label == "Pages behind")
        #expect(ThemeColorRole.accentText.label == "Main button text")
        #expect(ThemeColorRole.allCases.count == 16)
    }

    @Test func addingTheMissingVersionCopiesTheOtherOne() throws {
        var draft = ThemeDraft(editing: stock("Nord"))
        draft.content.dark = nil
        #expect(draft.missingAppearance() == .dark)
        #expect(!draft.hasBothAppearances)
        draft.addVersion(.dark)
        #expect(draft.hasBothAppearances)
        #expect(draft.content.dark == draft.content.light)
        #expect(draft.missingAppearance() == nil)
    }
}
