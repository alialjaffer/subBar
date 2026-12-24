import GtkKit

public enum FieldSize: Sendable {
    case standard, large
}

extension Entry {
    @MainActor
    @discardableResult
    public func themedField(_ size: FieldSize = .standard, isInvalid: Bool = false) -> Self {
        css(size == .large ? "field-large" : "field")
        if isInvalid { css("error") }
        return self
    }
}
