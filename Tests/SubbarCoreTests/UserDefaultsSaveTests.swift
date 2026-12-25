import Foundation
import Testing
@testable import SubbarCore

@Suite struct UserDefaultsSaveTests {
    @Test func savedValuesAreReadBack() throws {
        let suite = "subbar-test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.save("nord", forKey: "text")
        defaults.save(true, forKey: "switch")
        defaults.save(6, forKey: "number")
        defaults.save(["a"], forKey: "list")
        defaults.save(Data([1, 2]), forKey: "data")
        #expect(defaults.string(forKey: "text") == "nord")
        #expect(defaults.bool(forKey: "switch"))
        #expect(defaults.integer(forKey: "number") == 6)
        #expect(defaults.stringArray(forKey: "list") == ["a"])
        #expect(defaults.data(forKey: "data") == Data([1, 2]))
        #if os(Linux)
        let environment = ProcessInfo.processInfo.environment
        let folder = environment["XDG_CONFIG_HOME"] ?? (environment["HOME"] ?? NSHomeDirectory()) + "/.config"
        let file = URL(filePath: folder).appending(path: "\(suite).plist")
        defer { try? FileManager.default.removeItem(at: file) }
        let saved = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as? [String: Any]
        #expect(Set(saved?.keys.map(\.self) ?? []) == ["text", "switch", "number", "list", "data"])
        #endif
        defaults.save(nil, forKey: "text")
        #expect(defaults.string(forKey: "text") == nil)
    }
}
