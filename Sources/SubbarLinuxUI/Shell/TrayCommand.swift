package enum TrayCommand: CaseIterable {
    case open, addSubscription, quit

    package var title: String {
        switch self {
        case .open: "Open subBar"
        case .addSubscription: "Add subscription"
        case .quit: "Quit"
        }
    }
}
