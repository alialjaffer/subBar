import Foundation
import Testing

@Suite struct CodeStyleTests {
    @Test func sourcesHaveNoComments() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardizedFileURL
        var offenders: [String] = []
        for folder in ["Sources", "Tests"] {
            let files = FileManager.default.enumerator(at: root.appending(path: folder), includingPropertiesForKeys: nil)?
                .compactMap { $0 as? URL }
                .filter { $0.pathExtension == "swift" && $0.lastPathComponent != "CodeStyleTests.swift" } ?? []
            for file in files {
                let text = try String(contentsOf: file, encoding: .utf8)
                for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                    let code = line.trimmingCharacters(in: .whitespaces)
                    if code.hasPrefix("//") || code.hasPrefix("/*") || (line.range(of: "(?<![:/])//", options: .regularExpression) != nil) {
                        offenders.append("\(file.lastPathComponent):\(index + 1)")
                    }
                }
            }
        }
        #expect(offenders.isEmpty, "Remove the comments at \(offenders.joined(separator: ", "))")
    }

    @Test func settingsAreSavedOnBothSystems() throws {
        let sources = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources").standardizedFileURL
        let files = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" && $0.lastPathComponent != "UserDefaults+Save.swift" } ?? []
        #expect(!files.isEmpty)
        let offenders = try files.filter {
            try String(contentsOf: $0, encoding: .utf8).range(of: "[dD]efaults(\\.standard)?\\.set\\(", options: .regularExpression) != nil
        }
        #expect(offenders.isEmpty, "Use defaults.save in \(offenders.map(\.lastPathComponent).joined(separator: ", "))")
    }
}
