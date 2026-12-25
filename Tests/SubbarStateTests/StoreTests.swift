import Foundation
import SubbarCore
import Testing
@testable import SubbarState

@MainActor @Suite struct StoreTests {
    @Test func aFileThatCannotBeReadIsNeverOverwritten() {
        let file = FakeFile([plan("Mine")], error: CocoaError(.fileReadNoPermission))
        let store = SubscriptionStore(repository: file, secrets: NoSecrets())
        #expect(store.errorMessage != nil)
        store.save(plan("New"))
        store.addExamples(in: testDay.calendarMonth)
        #expect(file.items.map(\.name) == ["Mine"])
        #expect(store.subscriptions.isEmpty)

        file.repair()
        store.save(plan("New"))
        #expect(store.subscriptions.map(\.name) == ["Mine"])
        store.save(plan("New"))
        #expect(file.items.map(\.name) == ["Mine", "New"])
    }

    @Test func onlyUntouchedExamplesCountAsExamples() {
        let store = SubscriptionStore(repository: FakeFile([plan("Spotify", appID: 324_684_580)]), secrets: NoSecrets())
        #expect(!store.hasExamples)
        store.addExamples(in: testDay.calendarMonth)
        #expect(store.hasExamples)
        store.removeExamples()
        #expect(!store.hasExamples)
        #expect(store.subscriptions.map(\.name) == ["Spotify"])
    }

    @Test func savingAnOpenEditorKeepsAnIconFoundMeanwhile() {
        let original = plan("Netflix")
        let store = SubscriptionStore(repository: FakeFile([original]), secrets: NoSecrets())
        store.setApps([original.id: AppListing(id: 7, title: "Netflix", seller: "", artwork: URL(string: "https://x.test")!, genre: "Entertainment")])
        var edited = original
        edited.price = 12
        store.save(edited, editedFrom: original)
        #expect(store.subscriptions[0].appID == 7)
        #expect(store.subscriptions[0].category == .video)
        #expect(store.subscriptions[0].price == 12)
    }
}
