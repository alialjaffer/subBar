import Foundation

public struct TrayMenuItem {
    public var label: String
    public var enabled: Bool
    public var isSeparator: Bool
    public var checkmark: Bool?
    public var children: [TrayMenuItem]
    public var action: (@MainActor () -> Void)?

    public init(label: String, enabled: Bool = true, checkmark: Bool? = nil, children: [TrayMenuItem] = [], action: (@MainActor () -> Void)? = nil) {
        self.label = label
        self.enabled = enabled
        self.isSeparator = false
        self.checkmark = checkmark
        self.children = children
        self.action = action
    }

    public static func separator() -> TrayMenuItem {
        var item = TrayMenuItem(label: "")
        item.isSeparator = true
        return item
    }
}

final class MenuNode {
    let id: Int32
    let item: TrayMenuItem
    private(set) var children: [MenuNode] = []

    init(id: Int32, item: TrayMenuItem) {
        self.id = id
        self.item = item
    }

    func setChildren(_ nodes: [MenuNode]) {
        children = nodes
    }
}

@MainActor
public final class TrayMenu {
    public var items: [TrayMenuItem] {
        didSet {
            rebuild()
            onChange?()
        }
    }
    public init(items: [TrayMenuItem] = []) {
        self.items = items
        rebuild()
    }
    public func update(_ items: [TrayMenuItem]) {
        self.items = items
    }

    private(set) var root: MenuNode = MenuNode(id: 0, item: TrayMenuItem(label: ""))
    private(set) var nodes: [Int32: MenuNode] = [:]
    var onChange: (() -> Void)?

    func rebuild() {
        var nextID: Int32 = 1
        var lookup: [Int32: MenuNode] = [:]
        let rootNode = MenuNode(id: 0, item: TrayMenuItem(label: ""))
        lookup[0] = rootNode
        func build(_ items: [TrayMenuItem]) -> [MenuNode] {
            items.map { item in
                let node = MenuNode(id: nextID, item: item)
                nextID += 1
                lookup[node.id] = node
                node.setChildren(build(item.children))
                return node
            }
        }
        rootNode.setChildren(build(items))
        root = rootNode
        nodes = lookup
    }
}
