import Foundation
import Testing
@testable import SubbarCore

@Suite struct ImportSkillTests {
    private let skill: String

    init() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../.claude/skills/import-from-email/SKILL.md").standardizedFileURL
        skill = try String(contentsOf: file, encoding: .utf8)
    }

    @Test func theExampleImports() throws {
        let start = try #require(skill.range(of: "```csv\n")).upperBound
        let end = try #require(skill.range(of: "```", range: start..<skill.endIndex)).lowerBound
        let sheet = try SheetImport(Data(skill[start..<end].utf8), into: [], currency: "SAR")
        #expect(sheet.addedCount == 4)
        #expect(sheet.subscriptions.allSatisfy { $0.category != nil && $0.currency != "SAR" })
        #expect(sheet.subscriptions[2].badge == "WRK")
        #expect(sheet.subscriptions[3].endDate == CalendarDay(year: 2027, month: 1, day: 28))
    }

    @Test func theListsMatchTheApp() throws {
        #expect(try values(of: "category") == SubscriptionCategory.allCases.map(\.rawValue))
        #expect(try values(of: "billed") == BillingCycle.allCases.map(\.rawValue))
    }

    private func values(of column: String) throws -> [String] {
        let row = try #require(skill.split(separator: "\n").first { $0.hasPrefix("| `\(column)` |") })
        let list = row.split(separator: ". ")[0]
        return list.split(separator: "`").enumerated().filter { $0.offset % 2 == 1 }.dropFirst().map { String($0.element) }
    }
}
