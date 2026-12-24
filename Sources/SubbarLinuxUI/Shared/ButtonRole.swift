import GtkKit

public enum ButtonRole: Sendable {
    case primary, secondary, danger, pill, icon

    public var cssClass: String {
        switch self {
        case .primary: "button-primary"
        case .secondary: "button-secondary"
        case .danger: "button-danger"
        case .pill: "button-pill"
        case .icon: "button-icon"
        }
    }
}

extension Widget {
    @MainActor
    @discardableResult
    public func buttonRole(_ role: ButtonRole) -> Self {
        css(role.cssClass)
    }
}
