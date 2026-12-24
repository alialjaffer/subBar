import CGio

@MainActor
public final class TrayIcon {
    public init(id: String, title: String, iconName: String, iconThemePath: String? = nil, menu: TrayMenu? = nil, onActivate: @escaping @MainActor (Int, Int, String?) -> Void) {
    }
    public func update(title: String, iconName: String, toolTip: String, needsAttention: Bool) {}
    public var isShown: Bool { false }
    public var onShownChanged: ((Bool) -> Void)?
    public func remove() {}
}
