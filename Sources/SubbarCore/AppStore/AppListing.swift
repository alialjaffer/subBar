import Foundation

public struct AppListing: Identifiable, Hashable, Sendable {
    public let id: Int
    public let title: String
    public let seller: String
    public let artwork: URL

    public init(id: Int, title: String, seller: String, artwork: URL) {
        self.id = id
        self.title = title
        self.seller = seller
        self.artwork = artwork
    }

    public var brandName: String {
        let end = [":", " - ", " – ", " | "]
            .compactMap { title.range(of: $0)?.lowerBound }
            .min() ?? title.endIndex
        return title[..<end].trimmingCharacters(in: .whitespaces)
    }

    public func isExactMatch(for name: String) -> Bool {
        brandName.compare(
            name.trimmingCharacters(in: .whitespaces),
            options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }
}
