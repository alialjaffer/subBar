import Foundation
import SubbarCore
import Testing
@testable import SubbarState

@Suite struct SubscriptionDraftTests {
    private let day = CalendarDay(year: 2026, month: 12, day: 25)
    private var empty: SubscriptionDraft { SubscriptionDraft(nil, day: day, mainCurrency: "USD") }

    @Test func aSubscriptionHasNoLimits() throws {
        var draft = empty
        draft.name = "Claude"
        draft.price = 20
        #expect(draft.suggestedUsage == .claude)
        #expect(try #require(draft.subscription).usage == nil)
        draft.choose(.usage)
        let both = try #require(draft.subscription)
        #expect(both.usage == .claude)
        #expect(both.hasCharges)
        #expect(both.price == 20)
    }

    @Test func topUpCreditsNeedNoPriceOrDate() throws {
        var draft = empty
        draft.choose(.usage)
        #expect(draft.subscription == nil)
        draft.choose(UsageProvider.openRouter)
        let saved = try #require(draft.subscription)
        #expect(saved.name == "OpenRouter")
        #expect(!saved.hasCharges)
        #expect(saved.category == .ai)
        #expect(!SubscriptionDraft(saved, day: day, mainCurrency: "USD").isChanged)
    }

    @Test func changingTheServiceKeepsYourOwnName() {
        var draft = empty
        draft.choose(.usage)
        draft.choose(UsageProvider.chatGPT)
        #expect(draft.name == "ChatGPT")
        draft.choose(UsageProvider.claude)
        #expect(draft.name == "Claude")
        draft.name = "Mine"
        draft.choose(UsageProvider.gemini)
        #expect(draft.name == "Mine")
        #expect(draft.appID == UsageProvider.gemini.profile.appID)
    }

    @Test func aWrongLimitCanBeRemoved() throws {
        var item = Subscription(name: "Spotify", price: 6, currency: "USD", cycle: .monthly, firstCharge: day, usage: .claude)
        item.clock = .weekly
        var draft = SubscriptionDraft(item, day: day, mainCurrency: "USD")
        #expect(draft.kind == .usage)
        draft.choose(.subscription)
        let saved = try #require(draft.subscription)
        #expect(saved.usage == nil)
        #expect(saved.price == 6)
        #expect(draft.isChanged)
    }

    @Test func twoLimitGroupsAreTheMost() {
        let groups = ["a", "b", "c"].map { LimitGroup(id: $0, name: $0, meters: []) }
        var draft = SubscriptionDraft(plan("Gemini", usage: .gemini), day: testDay, mainCurrency: "USD")
        #expect(draft.shownGroups(of: groups) == ["a", "b"])
        draft.toggleGroup("c", of: groups)
        #expect(draft.subscription?.limitGroups == ["a", "c"])
        draft.toggleGroup("a", of: groups)
        draft.toggleGroup("c", of: groups)
        #expect(draft.shownGroups(of: groups) == ["c"])
        draft.toggleGroup("a", of: groups)
        #expect(draft.shownGroups(of: groups) == ["c", "a"])
        draft.choose(UsageProvider.claude)
        #expect(draft.limitGroups.isEmpty)
    }
}
