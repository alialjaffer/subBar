#if os(Linux)
import Foundation
import Testing
@testable import SubbarCore

@Suite(.enabled(if: ProcessInfo.processInfo.environment["SUBBAR_TEST_KEYRING"] != nil))
struct KeyringTests {
    @Test func savesReplacesAndDeletesKeys() throws {
        let store = KeyringStore(service: "com.subbar.app.tests")
        let (first, second) = (UUID(), UUID())
        #expect(try store.read(first) == nil)
        try store.save("one", for: first)
        try store.save("two", for: second)
        try store.save("three", for: first)
        #expect(try store.read(first) == "three")
        #expect(try store.read(second) == "two")
        try store.delete(first)
        try store.delete(second)
        try store.delete(first)
        #expect(try store.read(first) == nil)
    }
}
#endif
