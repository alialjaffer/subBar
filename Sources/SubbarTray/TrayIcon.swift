import CGio
import Foundation

final class WeakIconBox {
    weak var icon: TrayIcon?
    init(_ icon: TrayIcon) { self.icon = icon }
}

@MainActor
public final class TrayIcon {
    private static var nextNumber = 0

    public let id: String
    public var onShownChanged: ((Bool) -> Void)?
    public var onSecondaryActivate: (@MainActor (Int, Int, String?) -> Void)?
    public var onContextMenu: (@MainActor (Int, Int, String?) -> Void)?
    public var onScroll: (@MainActor (Int, String) -> Void)?
    public private(set) var isShown: Bool = false {
        didSet {
            if oldValue != isShown { onShownChanged?(isShown) }
        }
    }

    var title: String
    var iconName: String
    var iconThemePath: String
    var toolTip: String = ""
    var needsAttention: Bool = false
    var activationToken: String?
    let onActivate: @MainActor (Int, Int, String?) -> Void

    private(set) var connection: OpaquePointer?
    private let busName: String
    let itemPath = "/StatusNotifierItem"
    let menuPath = "/MenuBar"
    var nodeInfo: UnsafeMutablePointer<GDBusNodeInfo>?
    var registration: UInt32 = 0
    var menuService: DBusMenuService?
    private var ownNameID: UInt32 = 0
    private var nameOwnerWatchID: UInt32 = 0
    private var watcherPropertyWatchID: UInt32 = 0
    private var hostSignalWatchID: UInt32 = 0
    private var nameOwned = false
    var pendingRefreshSource: UInt32 = 0
    var removed = false
    private var currentMenu: TrayMenu?

    public init(id: String, title: String, iconName: String, iconThemePath: String? = nil, menu: TrayMenu? = nil, onActivate: @escaping @MainActor (Int, Int, String?) -> Void) {
        self.id = id
        self.title = title
        self.iconName = iconName
        self.iconThemePath = iconThemePath ?? ""
        self.onActivate = onActivate
        self.currentMenu = menu
        TrayIcon.nextNumber += 1
        self.busName = "org.kde.StatusNotifierItem-\(ProcessInfo.processInfo.processIdentifier)-\(TrayIcon.nextNumber)"
        start()
    }

    private func start() {
        var error: UnsafeMutablePointer<GError>?
        guard let connection = g_bus_get_sync(G_BUS_TYPE_SESSION, nil, &error) else {
            if let error { g_error_free(error) }
            return
        }
        if let error { g_error_free(error) }
        self.connection = connection
        if let menuService {
            menuService.remove()
        }
        registerItem(connection)
        if let menu = currentMenu {
            menuService = DBusMenuService(connection: connection, path: menuPath, menu: menu, iconThemePath: iconThemePath)
        }
        ownName(connection)
        subscribeWatcher(connection)
        refreshWatcher()
    }


    private func registerItem(_ connection: OpaquePointer) {
        guard let info = g_dbus_node_info_new_for_xml(itemXML, nil) else { return }
        nodeInfo = info
        guard let interface = g_dbus_node_info_lookup_interface(info, "org.kde.StatusNotifierItem") else { return }
        var vtable = GDBusInterfaceVTable()
        vtable.method_call = itemMethodCall
        vtable.get_property = itemGetProperty
        vtable.set_property = nil
        let box = retainBox(WeakIconBox(self))
        registration = g_dbus_connection_register_object(connection, itemPath, interface, &vtable, box, releaseBox, nil)
    }

    private func ownName(_ connection: OpaquePointer) {
        let box = retainBox(WeakIconBox(self))
        ownNameID = g_bus_own_name_on_connection(connection, busName, GBusNameOwnerFlags(rawValue: 0), nameAcquired, nameLost, box, releaseBox)
    }

    private func subscribeWatcher(_ connection: OpaquePointer) {
        nameOwnerWatchID = g_dbus_connection_signal_subscribe(
            connection, "org.freedesktop.DBus", "org.freedesktop.DBus", "NameOwnerChanged",
            "/org/freedesktop/DBus", "org.kde.StatusNotifierWatcher", GDBusSignalFlags(rawValue: 0),
            watcherOwnerChanged, retainBox(WeakIconBox(self)), releaseBox)
        watcherPropertyWatchID = g_dbus_connection_signal_subscribe(
            connection, "org.kde.StatusNotifierWatcher", "org.freedesktop.DBus.Properties", "PropertiesChanged",
            "/StatusNotifierWatcher", nil, GDBusSignalFlags(rawValue: 0),
            watcherSignalChanged, retainBox(WeakIconBox(self)), releaseBox)
        hostSignalWatchID = g_dbus_connection_signal_subscribe(
            connection, "org.kde.StatusNotifierWatcher", "org.kde.StatusNotifierWatcher", "StatusNotifierHostRegistered",
            "/StatusNotifierWatcher", nil, GDBusSignalFlags(rawValue: 0),
            watcherSignalChanged, retainBox(WeakIconBox(self)), releaseBox)
    }

    func nameWasAcquired() {
        nameOwned = true
        scheduleWatcherRefresh()
    }

    func nameWasLost() {
        nameOwned = false
    }

    func watcherNameChanged(to owner: String) {
        scheduleWatcherRefresh()
    }

    func watcherChanged() {
        scheduleWatcherRefresh()
    }

    func scheduleWatcherRefresh() {
        guard !removed, pendingRefreshSource == 0 else { return }
        pendingRefreshSource = g_idle_add_full(200, refreshIdleCallback, retainBox(WeakIconBox(self)), releaseBox)
    }

    func watcherRefreshNow() {
        pendingRefreshSource = 0
        refreshWatcher()
    }

    func refreshWatcher() {
        guard let connection, !removed else { return }
        let present = hasOwner(connection, "org.kde.StatusNotifierWatcher")
        if !present {
            updateShown(false)
            return
        }
        if nameOwned { registerWithWatcher() }
        updateShown(hostRegistered(connection))
    }

    private func updateShown(_ value: Bool) {
        if isShown != value { isShown = value }
    }

    private func hasOwner(_ connection: OpaquePointer, _ name: String) -> Bool {
        var error: UnsafeMutablePointer<GError>?
        let parameters = makeTuple([g_variant_new_string(name)])
        let result = g_dbus_connection_call_sync(connection, "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "GetNameOwner", parameters, nil, GDBusCallFlags(rawValue: 0), 1000, nil, &error)
        if let error { g_error_free(error) }
        if let result { g_variant_unref(result) }
        return result != nil
    }

    private func registerWithWatcher() {
        guard let connection, nameOwned else { return }
        var error: UnsafeMutablePointer<GError>?
        let parameters = makeTuple([g_variant_new_string(busName)])
        let result = g_dbus_connection_call_sync(connection, "org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.kde.StatusNotifierWatcher", "RegisterStatusNotifierItem", parameters, nil, GDBusCallFlags(rawValue: 0), 1000, nil, &error)
        if let error { g_error_free(error) }
        if let result { g_variant_unref(result) }
    }

    private func hostRegistered(_ connection: OpaquePointer) -> Bool {
        var error: UnsafeMutablePointer<GError>?
        let parameters = makeTuple([g_variant_new_string("org.kde.StatusNotifierWatcher"), g_variant_new_string("IsStatusNotifierHostRegistered")])
        let result = g_dbus_connection_call_sync(connection, "org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.freedesktop.DBus.Properties", "Get", parameters, nil, GDBusCallFlags(rawValue: 0), 1000, nil, &error)
        if let error { g_error_free(error) }
        guard let result else { return false }
        defer { g_variant_unref(result) }
        let wrapped = childVariant(result, 0)
        defer { g_variant_unref(wrapped) }
        let value = g_variant_get_variant(wrapped)
        defer { g_variant_unref(value) }
        return g_variant_get_boolean(value) != 0
    }

    public func remove() {
        guard !removed else { return }
        removed = true
        if let connection {
            if registration != 0 {
                g_dbus_connection_unregister_object(connection, registration)
                registration = 0
            }
            if nameOwnerWatchID != 0 { g_dbus_connection_signal_unsubscribe(connection, nameOwnerWatchID) }
            if watcherPropertyWatchID != 0 { g_dbus_connection_signal_unsubscribe(connection, watcherPropertyWatchID) }
            if hostSignalWatchID != 0 { g_dbus_connection_signal_unsubscribe(connection, hostSignalWatchID) }
            if ownNameID != 0 { g_bus_unown_name(ownNameID) }
            if pendingRefreshSource != 0 {
                g_source_remove(pendingRefreshSource)
                pendingRefreshSource = 0
            }
            menuService?.remove()
            menuService = nil
            if let nodeInfo {
                g_dbus_node_info_unref(nodeInfo)
                self.nodeInfo = nil
            }
            g_object_unref(UnsafeMutableRawPointer(connection))
        }
        updateShown(false)
        self.connection = nil
    }
}
