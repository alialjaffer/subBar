import Foundation
import Testing
@testable import SubbarCore

private actor CallLog {
    private(set) var lookups: [Set<Int>] = []
    func record(_ ids: Set<Int>) { lookups.append(ids) }
}

private struct FakeCatalog: AppCatalog {
    let log = CallLog()

    func search(_ term: String) async throws -> [AppListing] { [] }

    func listings(for ids: Set<Int>) async throws -> [AppListing] {
        await log.record(ids)
        return ids.map {
            AppListing(id: $0, title: "App", seller: "Seller", artwork: URL(string: "https://example.com/\($0)")!)
        }
    }

    func artwork(at url: URL) async throws -> Data { Data(url.lastPathComponent.utf8) }
}

@Suite struct AppStoreTests {
    private func listing(_ title: String) -> AppListing {
        AppListing(id: 1, title: title, seller: "", artwork: URL(string: "https://example.com")!)
    }

    @Test func regionsWithoutAStorefrontUseTheUSStore() {
        #expect(AppStoreClient.storefront(for: "SA") == "SA")
        #expect(AppStoreClient.storefront(for: "001") == "US")
        #expect(AppStoreClient.storefront(for: nil) == "US")
    }

    @Test func exactMatchIgnoresTheTaglineOnly() {
        #expect(listing("Spotify: Music and Podcasts").isExactMatch(for: "spotify "))
        #expect(listing("Discord - Talk, Play, Hang Out").isExactMatch(for: "Discord"))
        #expect(!listing("Gym Workout Tracker").isExactMatch(for: "Gym"))
    }

    @Test func decodesListingsAndRequestsSmallArtwork() throws {
        let json = """
            {"resultCount": 1, "results": [{"trackId": 7, "trackName": "A", "sellerName": "B",
            "artworkUrl512": "https://example.com/icon.png/512x512bb.jpg"}]}
            """
        let listings = try AppStoreResponse.listings(from: Data(json.utf8))
        #expect(listings.first?.artwork.absoluteString == "https://example.com/icon.png/256x256bb.png")
    }

    @Test func iconsAreFetchedInOneBatchThenReadFromDisk() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let catalog = FakeCatalog()
        let cache = IconCache(folder: folder, catalog: catalog)
        let ids = Set(1...20)

        #expect(await cache.stored(ids).isEmpty)
        #expect(try await cache.download(ids).count == 20)
        #expect(await cache.stored(ids).count == 20)
        #expect(try await cache.download([]).isEmpty)
        #expect(await catalog.log.lookups == [ids])

        await cache.removeAll(except: [3])
        #expect(await cache.stored(ids) == [3: Data("3".utf8)])
    }
}
