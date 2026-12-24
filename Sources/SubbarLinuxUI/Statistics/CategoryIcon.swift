import SubbarCore
import SubbarLinuxStyle

enum CategoryIcon {
    static func name(for category: SubscriptionCategory) -> IconName {
        switch category {
        case .ai: .sparkles
        case .video: .playTV
        case .music: .musicNote
        case .games: .gamecontroller
        case .work: .briefcase
        case .storage: .externaldrive
        case .learning: .graduationcap
        case .news: .newspaper
        case .health: .heart
        case .social: .conversation
        case .finance: .banknote
        case .shopping: .bag
        case .utilities: .wrench
        case .other: .grid
        }
    }
}
