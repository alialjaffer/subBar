import Foundation

public enum SubscriptionCategory: String, Codable, CaseIterable, Sendable {
    case ai, video, music, games, work, storage, learning, news, health, social, finance, shopping, utilities, other

    private static let storageNames = ["icloud", "dropbox", "google one", "onedrive", "drive"]

    private static let genres: [String: SubscriptionCategory] = [
        "Entertainment": .video, "Photo & Video": .video, "Music": .music, "Games": .games,
        "Productivity": .work, "Business": .work, "Developer Tools": .work, "Graphics & Design": .work,
        "Education": .learning, "Reference": .learning, "Books": .news, "News": .news,
        "Magazines & Newspapers": .news, "Health & Fitness": .health, "Medical": .health, "Sports": .health,
        "Social Networking": .social, "Finance": .finance, "Shopping": .shopping, "Food & Drink": .shopping,
        "Utilities": .utilities,
    ]

    public static func suggested(name: String, genre: String?, usage: UsageProvider?) -> SubscriptionCategory? {
        if usage != nil || UsageProvider.matching(name) != nil { return .ai }
        let name = name.lowercased()
        if storageNames.contains(where: name.contains) { return .storage }
        return genre.flatMap { genres[$0] }
    }
}
