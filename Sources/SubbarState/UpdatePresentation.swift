extension UpdateModel {
    package enum Control: Equatable {
        case check, checking, installing
        case install(String)

        package var title: String {
            switch self {
            case .check: "Check for updates"
            case .checking: "Checking…"
            case .install(let version): "Update to \(version)"
            case .installing: "Updating…"
            }
        }

        package var isEnabled: Bool { self != .checking && self != .installing }
    }

    package enum Caption: Equatable { case version, current, restarting }

    package enum Card: Equatable {
        case news(title: String, changes: [String], hidden: Int)
        case problem(String)
    }

    private static let shownChanges = 4

    package var control: Control? {
        guard canUpdate else { return nil }
        return switch activity {
        case .checking: .checking
        case .installing: .installing
        case .none: version.map(Control.install) ?? .check
        }
    }

    package var caption: Caption {
        if activity == .installing { return .restarting }
        return isConfirmedCurrent ? .current : .version
    }

    package var offersNews: Bool { isAvailable && activity != .installing && !changes.isEmpty }

    package var card: Card? {
        if let problem { return .problem(problem) }
        guard showsNews, offersNews, let version else { return nil }
        return .news(
            title: "New in \(version)", changes: Array(changes.prefix(Self.shownChanges)),
            hidden: max(changes.count - Self.shownChanges, 0))
    }

    package func perform(_ control: Control) async {
        switch control {
        case .check: await check()
        case .install: await install()
        case .checking, .installing: break
        }
    }
}
