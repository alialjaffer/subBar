import CGio

enum MenuProperties {
    static func allNames(for node: MenuNode) -> [String] {
        if node.id == 0 {
            return ["children-display"]
        }
        if node.item.isSeparator {
            return ["type", "visible", "enabled"]
        }
        var names = ["label", "enabled", "visible", "type"]
        if node.item.checkmark != nil {
            names.append("toggle-type")
            names.append("toggle-state")
        }
        if !node.children.isEmpty {
            names.append("children-display")
        }
        return names
    }

    static func value(for node: MenuNode, name: String) -> OpaquePointer? {
        if node.id == 0 {
            if name == "children-display" {
                return g_variant_new_string("submenu")
            }
            return nil
        }
        if node.item.isSeparator {
            switch name {
            case "type": return g_variant_new_string("separator")
            case "visible": return makeBool(true)
            case "enabled": return makeBool(true)
            default: return nil
            }
        }
        switch name {
        case "label":
            return g_variant_new_string(node.item.label)
        case "enabled":
            return makeBool(node.item.enabled)
        case "visible":
            return makeBool(true)
        case "type":
            return g_variant_new_string("standard")
        case "toggle-type":
            return node.item.checkmark == nil ? nil : g_variant_new_string("checkmark")
        case "toggle-state":
            guard let checked = node.item.checkmark else { return nil }
            return g_variant_new_int32(checked ? 1 : 0)
        case "children-display":
            return node.children.isEmpty ? nil : g_variant_new_string("submenu")
        default:
            return nil
        }
    }

    static func entries(for node: MenuNode, filter: [String]) -> [(String, OpaquePointer)] {
        let names = filter.isEmpty ? allNames(for: node) : filter
        var entries: [(String, OpaquePointer)] = []
        for name in names {
            if let variant = value(for: node, name: name) {
                entries.append((name, variant))
            }
        }
        return entries
    }

    static func layoutNode(_ node: MenuNode, depth: Int32, filter: [String]) -> OpaquePointer {
        let children: [OpaquePointer]
        if depth == 0 {
            children = []
        } else {
            let nextDepth = depth < 0 ? depth : depth - 1
            children = node.children.map { layoutNode($0, depth: nextDepth, filter: filter) }
        }
        return makeTuple([
            g_variant_new_int32(node.id),
            makeDict(entries(for: node, filter: filter)),
            makeVariantArray(children),
        ])
    }
}
