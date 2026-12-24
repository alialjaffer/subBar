import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol AppCatalog: Sendable {
    func search(_ term: String) async throws -> [AppListing]
    func listings(for ids: Set<Int>) async throws -> [AppListing]
    func artwork(at url: URL) async throws -> Data
}

public struct AppStoreClient: AppCatalog {
    private static let resultLimit = 8

    private let session: URLSession
    private let country: String

    public init(session: URLSession = .shared, country: String = Locale.current.region?.identifier ?? "US") {
        self.session = session
        self.country = country
    }

    public func search(_ term: String) async throws -> [AppListing] {
        try await fetch("search", [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "entity", value: "software"),
            URLQueryItem(name: "limit", value: String(Self.resultLimit)),
        ])
    }

    public func listings(for ids: Set<Int>) async throws -> [AppListing] {
        let list = ids.sorted().map(String.init).joined(separator: ",")
        return try await fetch("lookup", [URLQueryItem(name: "id", value: list)])
    }

    public func artwork(at url: URL) async throws -> Data {
        try await data(from: url)
    }

    private func fetch(_ path: String, _ query: [URLQueryItem]) async throws -> [AppListing] {
        let url = URL(string: "https://itunes.apple.com")!
            .appending(path: path)
            .appending(queryItems: query + [URLQueryItem(name: "country", value: country)])
        return try AppStoreResponse.listings(from: await data(from: url))
    }

    private func data(from url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}

struct AppStoreResponse: Decodable {
    struct Item: Decodable {
        let trackId: Int
        let trackName: String
        let sellerName: String
        let artworkUrl512: URL
        let primaryGenreName: String?
    }

    let results: [Item]

    static func listings(from data: Data) throws -> [AppListing] {
        try JSONDecoder().decode(Self.self, from: data).results.map { item in
            AppListing(
                id: item.trackId,
                title: item.trackName,
                seller: item.sellerName,
                artwork: item.artworkUrl512.deletingLastPathComponent().appending(path: "256x256bb.png"),
                genre: item.primaryGenreName)
        }
    }
}
