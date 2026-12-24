import SubbarCore

extension SubscriptionCategory {
    package var symbol: String {
        switch self {
        case .ai: "sparkles"
        case .video: "play.tv"
        case .music: "music.note"
        case .games: "gamecontroller"
        case .work: "briefcase"
        case .storage: "externaldrive"
        case .learning: "graduationcap"
        case .news: "newspaper"
        case .health: "heart"
        case .social: "bubble.left.and.bubble.right"
        case .finance: "banknote"
        case .shopping: "bag"
        case .utilities: "wrench.and.screwdriver"
        case .other: "square.grid.2x2"
        }
    }
}
