import CGio

extension TrayIcon {
    public func update(title: String, iconName: String, toolTip: String, needsAttention: Bool) {
        guard !removed else { return }
        let oldTitle = self.title
        let oldIcon = self.iconName
        let oldToolTip = self.toolTip
        let oldAttention = self.needsAttention
        self.title = title
        self.iconName = iconName
        self.toolTip = toolTip
        self.needsAttention = needsAttention
        guard let connection else { return }
        var changed: [(String, OpaquePointer)] = []
        if oldTitle != title {
            changed.append(("Title", g_variant_new_string(title)))
            emitSignal(connection: connection, path: itemPath, interface: "org.kde.StatusNotifierItem", name: "NewTitle", parameters: nil)
        }
        if oldIcon != iconName {
            changed.append(("IconName", g_variant_new_string(iconName)))
            changed.append(("AttentionIconName", g_variant_new_string(iconName)))
            emitSignal(connection: connection, path: itemPath, interface: "org.kde.StatusNotifierItem", name: "NewIcon", parameters: nil)
            emitSignal(connection: connection, path: itemPath, interface: "org.kde.StatusNotifierItem", name: "NewAttentionIcon", parameters: nil)
        }
        if oldToolTip != toolTip || oldTitle != title {
            changed.append(("ToolTip", makeTooltip(iconName: iconName, title: title, description: toolTip)))
            emitSignal(connection: connection, path: itemPath, interface: "org.kde.StatusNotifierItem", name: "NewToolTip", parameters: nil)
        }
        if oldAttention != needsAttention {
            let status = needsAttention ? "NeedsAttention" : "Active"
            changed.append(("Status", g_variant_new_string(status)))
            emitSignal(connection: connection, path: itemPath, interface: "org.kde.StatusNotifierItem", name: "NewStatus", parameters: makeTuple([g_variant_new_string(status)]))
        }
        if !changed.isEmpty {
            emitPropertiesChanged(connection: connection, path: itemPath, interface: "org.kde.StatusNotifierItem", changed: changed)
        }
    }

    func property(named name: String) -> OpaquePointer? {
        switch name {
        case "Category": return g_variant_new_string("ApplicationStatus")
        case "Id": return g_variant_new_string(id)
        case "Title": return g_variant_new_string(title)
        case "Status": return g_variant_new_string(needsAttention ? "NeedsAttention" : "Active")
        case "WindowId": return g_variant_new_int32(0)
        case "IconThemePath": return g_variant_new_string(iconThemePath)
        case "IconName": return g_variant_new_string(iconName)
        case "IconPixmap": return makePixmaps()
        case "OverlayIconName": return g_variant_new_string("")
        case "OverlayIconPixmap": return makePixmaps()
        case "AttentionIconName": return g_variant_new_string(iconName)
        case "AttentionIconPixmap": return makePixmaps()
        case "AttentionMovieName": return g_variant_new_string("")
        case "ToolTip": return makeTooltip(iconName: iconName, title: title, description: toolTip)
        case "Menu": return g_variant_new_object_path(menuService == nil ? "/" : menuPath)
        case "ItemIsMenu": return makeBool(false)
        default: return nil
        }
    }

    private func consumeToken() -> String? {
        let token = activationToken
        activationToken = nil
        return token
    }

    func handleMethod(name: String, parameters: OpaquePointer?, invocation: OpaquePointer) {
        switch name {
        case "Activate":
            guard let parameters else { return }
            let x = Int(childInt32(parameters, 0))
            let y = Int(childInt32(parameters, 1))
            onActivate(x, y, consumeToken())
        case "SecondaryActivate":
            guard let parameters else { return }
            let x = Int(childInt32(parameters, 0))
            let y = Int(childInt32(parameters, 1))
            let token = consumeToken()
            if let callback = onSecondaryActivate { callback(x, y, token) } else { onActivate(x, y, token) }
        case "ContextMenu":
            guard let parameters else { return }
            let x = Int(childInt32(parameters, 0))
            let y = Int(childInt32(parameters, 1))
            let token = consumeToken()
            if let callback = onContextMenu { callback(x, y, token) } else { onActivate(x, y, token) }
        case "Scroll":
            guard let parameters else { return }
            let delta = Int(childInt32(parameters, 0))
            let orientation = childString(parameters, 1)
            onScroll?(delta, orientation)
        case "ProvideXdgActivationToken":
            guard let parameters else { return }
            activationToken = childString(parameters, 0)
        default:
            break
        }
        g_dbus_method_invocation_return_value(invocation, nil)
    }
}
