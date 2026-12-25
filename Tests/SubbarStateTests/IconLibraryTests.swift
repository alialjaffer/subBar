import Foundation
import SubbarCore
import Testing
@testable import SubbarState

private struct CountingCatalog: AppCatalog {
    let counts = Counts()
    var failures = 0
    var payload = Data([1, 2, 3])
    var stalled: Set<Int> = []

    func search(_ term: String) async throws -> [AppListing] { [] }

    func listings(for ids: Set<Int>) async throws -> [AppListing] {
        if counts.add("lookup") <= failures { throw URLError(.timedOut) }
        return ids.sorted().map {
            AppListing(id: $0, title: "App \($0)", seller: "", artwork: URL(string: "https://x.test/\($0)")!)
        }
    }

    func artwork(at url: URL) async throws -> Data {
        _ = counts.add("artwork")
        if let id = Int(url.lastPathComponent), stalled.contains(id) { try await Task.sleep(for: .seconds(60)) }
        return payload
    }
}

private struct StoredImage: IconImage, Equatable {
    let data: Data

    init?(data: Data) {
        guard !data.isEmpty else { return nil }
        self.data = data
    }

    func tinted(_ tint: IconTint) -> StoredImage? { self }
}

@MainActor @Suite struct IconLibraryTests {
    @Test func loadPreservesExistingMemoryAndDiskIcons() async throws {
        let folder = scratchFolder()
        let catalog = CountingCatalog()
        let cache = IconCache(folder: folder, catalog: catalog)
        let icons = IconLibrary<StoredImage>(catalog: catalog, cache: cache)

        #expect(await icons.sync(with: [1, 2]))
        #expect(icons.images.keys.sorted() == [1, 2])
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "1.png").path()))
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "2.png").path()))

        #expect(await icons.load([3]))
        #expect(icons.images.keys.sorted() == [1, 2, 3])
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "1.png").path()))
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "2.png").path()))
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "3.png").path()))
        #expect(catalog.counts["lookup"] == 2)
        #expect(catalog.counts["artwork"] == 3)
    }

    @Test func loadSkipsIconsAlreadyInMemoryOrOnDisk() async throws {
        let folder = scratchFolder()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let diskBytes = Data([9, 8, 7])
        try diskBytes.write(to: folder.appending(path: "10.png"), options: .atomic)
        let catalog = CountingCatalog()
        let cache = IconCache(folder: folder, catalog: catalog)
        let icons = IconLibrary<StoredImage>(catalog: catalog, cache: cache)

        #expect(await icons.load([10]))
        #expect(icons.images[10]?.data == diskBytes)
        #expect(catalog.counts["lookup"] == 0)
        #expect(catalog.counts["artwork"] == 0)

        #expect(await icons.load([10]))
        #expect(catalog.counts["lookup"] == 0)
    }

    @Test func loadFailureKeepsPreviouslyCachedIcons() async throws {
        let folder = scratchFolder()
        let catalog = CountingCatalog()
        let failing = CountingCatalog(failures: 1)
        let cache = IconCache(folder: folder, catalog: catalog)
        let icons = IconLibrary<StoredImage>(catalog: catalog, cache: cache)
        #expect(await icons.sync(with: [1]))

        let failingIcons = IconLibrary<StoredImage>(catalog: failing, cache: IconCache(folder: folder, catalog: failing))
        #expect(await failingIcons.load([1]))
        #expect(await !failingIcons.load([2]))
        #expect(failingIcons.images.keys.sorted() == [1])
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "1.png").path()))
    }

    @Test func oneStalledIconDoesNotHoldBackTheOthers() async throws {
        let folder = scratchFolder()
        let catalog = CountingCatalog(stalled: [1])
        let icons = IconLibrary<StoredImage>(catalog: catalog, cache: IconCache(folder: folder, catalog: catalog))
        let sync = Task { await icons.sync(with: [1, 2, 3]) }
        for _ in 0..<500 where icons.images.count < 2 { try await Task.sleep(for: .milliseconds(10)) }
        #expect(icons.images.keys.sorted() == [2, 3])
        sync.cancel()
        #expect(await !sync.value)
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "2.png").path()))
    }

    @Test func syncStillPrunesUnrequestedIcons() async throws {
        let folder = scratchFolder()
        let catalog = CountingCatalog()
        let cache = IconCache(folder: folder, catalog: catalog)
        let icons = IconLibrary<StoredImage>(catalog: catalog, cache: cache)

        #expect(await icons.sync(with: [1, 2]))
        #expect(await icons.sync(with: [2]))
        #expect(icons.images.keys.sorted() == [2])
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "1.png").path()))
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "2.png").path()))
    }
}
