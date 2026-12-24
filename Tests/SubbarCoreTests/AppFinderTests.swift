import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import SubbarCore

private actor Terms {
    private(set) var all: [String] = []
    func add(_ term: String) { all.append(term) }
}

private struct Shop: AppCatalog {
    let terms = Terms()

    func search(_ term: String) async throws -> [AppListing] {
        await terms.add(term)
        if term == "Broken" { throw URLError(.badServerResponse) }
        let url = URL(string: "https://example.com")!
        return [
            AppListing(id: 1, title: "\(term) Tracker", seller: "", artwork: url),
            AppListing(id: term == "ChatGPT" ? 6_448_311_069 : 2, title: "\(term): Tagline", seller: "", artwork: url),
        ]
    }

    func listings(for ids: Set<Int>) async throws -> [AppListing] { [] }
    func artwork(at url: URL) async throws -> Data { Data() }
}

private actor Batches {
    private(set) var all: [[String: AppListing]] = []
    func add(_ batch: [String: AppListing]) { all.append(batch) }
}

@Suite struct AppFinderTests {
    @Test func searchesEachNameOnceAndSurvivesFailures() async {
        let shop = Shop(), batches = Batches()
        await AppFinder(catalog: shop).find(["Netflix", "ChatGPT Plus", "Broken"]) { await batches.add($0) }
        #expect(await shop.terms.all.sorted() == ["Broken", "ChatGPT", "Netflix"])
        #expect(await batches.all.map { $0.mapValues(\.id) } == [["Netflix": 2, "ChatGPT Plus": 6_448_311_069]])
    }

    @Test func longListsAreSplit() async {
        let shop = Shop(), batches = Batches()
        await AppFinder(catalog: shop, searchesPerMinute: 10, minute: .zero)
            .find(Set((1...25).map { "Plan \($0)" })) { await batches.add($0) }
        #expect(await batches.all.map(\.count) == [10, 10, 5])
    }

    @Test func onlyNewRowsWithoutAnAppAreSearched() throws {
        let existing = Subscription(
            name: "Old", price: 1, currency: "USD", cycle: .monthly,
            firstCharge: CalendarDay(year: 2026, month: 1, day: 1))
        let sheet = try SheetImport(
            Data("name,price,first payment,app id\nOld,1,2026-01-01,\nNetflix,9,2026-01-01,\nSpotify,9,2026-01-01,324684580".utf8),
            into: [existing], currency: "USD")
        #expect(sheet.addedCount == 2)
        #expect(Array(sheet.addedWithoutApp.values) == ["Netflix"])
        #expect(sheet.subscriptions.last?.appID == 324_684_580)
    }
}
