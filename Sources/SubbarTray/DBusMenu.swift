import CGio

final class WeakMenuBox {
    weak var service: DBusMenuService?
    init(_ service: DBusMenuService) { self.service = service }
}

@MainActor
final class DBusMenuService {
    let path: String
    let menu: TrayMenu
    private let connection: OpaquePointer
    private let iconThemePath: String?
    private var nodeInfo: UnsafeMutablePointer<GDBusNodeInfo>?
    private var registration: UInt32 = 0
    private(set) var revision: UInt32 = 1

    init(connection: OpaquePointer, path: String, menu: TrayMenu, iconThemePath: String?) {
        self.connection = connection
        self.path = path
        self.menu = menu
        self.iconThemePath = iconThemePath
        register()
        menu.onChange = { [weak self] in self?.layoutChanged() }
    }

    private func register() {
        guard let info = g_dbus_node_info_new_for_xml(menuXML, nil) else { return }
        nodeInfo = info
        guard let interface = g_dbus_node_info_lookup_interface(info, "com.canonical.dbusmenu") else { return }
        var vtable = GDBusInterfaceVTable()
        vtable.method_call = menuMethodCall
        vtable.get_property = menuGetProperty
        vtable.set_property = nil
        let box = retainBox(WeakMenuBox(self))
        registration = g_dbus_connection_register_object(connection, path, interface, &vtable, box, releaseBox, nil)
    }

    func remove() {
        menu.onChange = nil
        if registration != 0 {
            g_dbus_connection_unregister_object(connection, registration)
            registration = 0
        }
        if let nodeInfo {
            g_dbus_node_info_unref(nodeInfo)
            self.nodeInfo = nil
        }
    }

    private func layoutChanged() {
        revision += 1
        emitLayoutUpdated(parent: 0)
    }

    func emitLayoutUpdated(parent: Int32) {
        let parameters = makeTuple([g_variant_new_uint32(revision), g_variant_new_int32(parent)])
        emitSignal(connection: connection, path: path, interface: "com.canonical.dbusmenu", name: "LayoutUpdated", parameters: parameters)
    }

    func property(named name: String) -> OpaquePointer? {
        switch name {
        case "Version": return g_variant_new_uint32(3)
        case "TextDirection": return g_variant_new_string("ltr")
        case "Status": return g_variant_new_string("normal")
        case "IconThemePath":
            if let path = iconThemePath, !path.isEmpty { return makeStringArray([path]) }
            return makeStringArray([])
        default: return nil
        }
    }

    func handleMethod(name: String, parameters: OpaquePointer?, invocation: OpaquePointer) {
        switch name {
        case "GetLayout": handleGetLayout(parameters, invocation)
        case "GetGroupProperties": handleGetGroupProperties(parameters, invocation)
        case "GetProperty": handleGetProperty(parameters, invocation)
        case "Event":
            handleEvent(parameters)
            g_dbus_method_invocation_return_value(invocation, nil)
        case "EventGroup": handleEventGroup(parameters, invocation)
        case "AboutToShow": handleAboutToShow(parameters, invocation)
        case "AboutToShowGroup": handleAboutToShowGroup(parameters, invocation)
        default: break
        }
    }

    private func handleGetLayout(_ parameters: OpaquePointer?, _ invocation: OpaquePointer) {
        guard let parameters else { return }
        let parentID = childInt32(parameters, 0)
        let depth = childInt32(parameters, 1)
        let namesVariant = childVariant(parameters, 2)
        let filter = stringArray(namesVariant)
        g_variant_unref(namesVariant)
        let node = menu.nodes[parentID] ?? menu.root
        let layout = MenuProperties.layoutNode(node, depth: depth, filter: filter)
        let result = makeTuple([g_variant_new_uint32(revision), layout])
        g_dbus_method_invocation_return_value(invocation, result)
    }

    private func handleGetGroupProperties(_ parameters: OpaquePointer?, _ invocation: OpaquePointer) {
        guard let parameters else { return }
        let idsVariant = childVariant(parameters, 0)
        let namesVariant = childVariant(parameters, 1)
        let ids = int32Array(idsVariant)
        let filter = stringArray(namesVariant)
        g_variant_unref(idsVariant)
        g_variant_unref(namesVariant)
        let nodes: [MenuNode]
        if ids.isEmpty {
            nodes = menu.nodes.keys.sorted().compactMap { menu.nodes[$0] }
        } else {
            nodes = ids.compactMap { menu.nodes[$0] }
        }
        let type = g_variant_type_new("a(ia{sv})")!
        defer { g_variant_type_free(type) }
        var builder = GVariantBuilder()
        g_variant_builder_init(&builder, type)
        for node in nodes {
            let entry = makeTuple([g_variant_new_int32(node.id), makeDict(MenuProperties.entries(for: node, filter: filter))])
            g_variant_builder_add_value(&builder, entry)
        }
        let result = makeTuple([g_variant_builder_end(&builder)])
        g_dbus_method_invocation_return_value(invocation, result)
    }

    private func handleGetProperty(_ parameters: OpaquePointer?, _ invocation: OpaquePointer) {
        guard let parameters else { return }
        let id = childInt32(parameters, 0)
        let name = childString(parameters, 1)
        guard let node = menu.nodes[id], let value = MenuProperties.value(for: node, name: name) else {
            g_dbus_method_invocation_return_dbus_error(invocation, "org.freedesktop.DBus.Error.InvalidArgs", "Unknown property")
            return
        }
        let result = makeTuple([g_variant_new_variant(value)])
        g_dbus_method_invocation_return_value(invocation, result)
    }

    private func handleEvent(_ parameters: OpaquePointer?) {
        guard let parameters else { return }
        let id = childInt32(parameters, 0)
        let eventName = childString(parameters, 1)
        perform(id: id, eventName: eventName)
    }

    private func handleEventGroup(_ parameters: OpaquePointer?, _ invocation: OpaquePointer) {
        guard let parameters else { return }
        let events = childVariant(parameters, 0)
        let count = Int(g_variant_n_children(events))
        var errors: [Int32] = []
        for index in 0..<count {
            let event = g_variant_get_child_value(events, gsize(index))!
            let id = childInt32(event, 0)
            let eventName = childString(event, 1)
            g_variant_unref(event)
            if menu.nodes[id] == nil {
                if !errors.contains(id) { errors.append(id) }
            } else {
                perform(id: id, eventName: eventName)
            }
        }
        g_variant_unref(events)
        let result = makeTuple([makeInt32Array(errors)])
        g_dbus_method_invocation_return_value(invocation, result)
    }

    private func perform(id: Int32, eventName: String) {
        guard eventName == "clicked", let node = menu.nodes[id] else { return }
        guard !node.item.isSeparator, node.item.enabled else { return }
        node.item.action?()
    }

    private func handleAboutToShow(_ parameters: OpaquePointer?, _ invocation: OpaquePointer) {
        guard let parameters else { return }
        let id = childInt32(parameters, 0)
        guard menu.nodes[id] != nil else {
            g_dbus_method_invocation_return_dbus_error(invocation, "org.freedesktop.DBus.Error.InvalidArgs", "Unknown menu item")
            return
        }
        g_dbus_method_invocation_return_value(invocation, makeTuple([makeBool(false)]))
    }

    private func handleAboutToShowGroup(_ parameters: OpaquePointer?, _ invocation: OpaquePointer) {
        guard let parameters else { return }
        let idsVariant = childVariant(parameters, 0)
        let ids = int32Array(idsVariant)
        g_variant_unref(idsVariant)
        let errors = ids.filter { menu.nodes[$0] == nil }
        let result = makeTuple([makeInt32Array([]), makeInt32Array(errors)])
        g_dbus_method_invocation_return_value(invocation, result)
    }
}

private func menuMethodCall(_ connection: OpaquePointer?, _ sender: UnsafePointer<CChar>?, _ objectPath: UnsafePointer<CChar>?, _ interfaceName: UnsafePointer<CChar>?, _ methodName: UnsafePointer<CChar>?, _ parameters: OpaquePointer?, _ invocation: OpaquePointer?, _ userData: UnsafeMutableRawPointer?) {
    guard let methodName, let invocation, let userData else { return }
    let service = boxValue(WeakMenuBox.self, from: userData).service
    let name = String(cString: methodName)
    let params = OptionalPointer(pointer: parameters)
    let inv = OptionalPointer(pointer: invocation)
    MainActor.assumeIsolated { service?.handleMethod(name: name, parameters: params.pointer, invocation: inv.pointer!) }
}

private func menuGetProperty(_ connection: OpaquePointer?, _ sender: UnsafePointer<CChar>?, _ objectPath: UnsafePointer<CChar>?, _ interfaceName: UnsafePointer<CChar>?, _ propertyName: UnsafePointer<CChar>?, _ error: UnsafeMutablePointer<UnsafeMutablePointer<GError>?>?, _ userData: UnsafeMutableRawPointer?) -> OpaquePointer? {
    guard let propertyName, let userData else { return nil }
    let service = boxValue(WeakMenuBox.self, from: userData).service
    let name = String(cString: propertyName)
    let result: VariantPointer? = MainActor.assumeIsolated {
        service?.property(named: name).map { VariantPointer(pointer: $0) }
    }
    return result?.pointer
}
