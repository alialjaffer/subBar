import Foundation
import Testing
@testable import SubbarCore

@Suite struct ImportSkillTests {
    private let skill: String
    private let folder: URL

    init() throws {
        folder = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../.claude/skills/import-from-email").standardizedFileURL
        skill = try String(contentsOf: folder.appending(path: "SKILL.md"), encoding: .utf8)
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

    @Test func theMailScriptCannotChangeEmail() throws {
        #expect(skill.contains("references/connect.md"))
        let guide = try String(contentsOf: folder.appending(path: "references/connect.md"), encoding: .utf8)
        #expect(guide.contains("scripts/read_mail.py"))
        let script = try String(contentsOf: folder.appending(path: "scripts/read_mail.py"), encoding: .utf8)
        for risk in ["smtplib", "STORE", "COPY", "MOVE", "expunge", "mail.append", "BODY[", "RFC822"] {
            #expect(!script.contains(risk), "The script contains \(risk)")
        }
        #expect(script.components(separatedBy: ".select(").count == script.components(separatedBy: "readonly=True").count)
    }

    private func values(of column: String) throws -> [String] {
        let row = try #require(skill.split(separator: "\n").first { $0.hasPrefix("| `\(column)` |") })
        let list = row.split(separator: ". ")[0]
        return list.split(separator: "`").enumerated().filter { $0.offset % 2 == 1 }.dropFirst().map { String($0.element) }
    }
}
