import sys
import dbus
import dbus.service
import dbus.mainloop.glib
from gi.repository import GLib

log_path = sys.argv[1]
WATCHER = "org.kde.StatusNotifierWatcher"
ITEM = "org.kde.StatusNotifierItem"
MENU = "com.canonical.dbusmenu"

def log(text):
    with open(log_path, "a") as handle:
        handle.write(text + "\n")
        handle.flush()

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
main_loop = GLib.MainLoop()

class Watcher(dbus.service.Object):
    def __init__(self):
        super().__init__(bus, "/StatusNotifierWatcher")
        self.service = None
        self.signals = set()
        self.layout_revision = None

    @dbus.service.method(WATCHER, in_signature="s", out_signature="")
    def RegisterStatusNotifierItem(self, service):
        self.service = str(service)
        log("registered:" + self.service)
        GLib.timeout_add(150, self.check_ready)

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ss", out_signature="v")
    def Get(self, interface, name):
        if name == "IsStatusNotifierHostRegistered":
            return dbus.Boolean(True)
        if name == "ProtocolVersion":
            return dbus.Int32(0)
        if name == "RegisteredStatusNotifierItems":
            items = [self.service] if self.service else []
            return dbus.Array(items, signature="s")
        raise dbus.exceptions.DBusException("Unknown property")

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        return {
            "IsStatusNotifierHostRegistered": dbus.Boolean(True),
            "ProtocolVersion": dbus.Int32(0),
            "RegisteredStatusNotifierItems": dbus.Array([self.service] if self.service else [], signature="s"),
        }

    def proxy(self):
        return bus.get_object(self.service, "/StatusNotifierItem", introspect=False)

    def menu(self):
        return dbus.Interface(bus.get_object(self.service, "/MenuBar", introspect=False), MENU)

    def prop(self, target, interface, name):
        return dbus.Interface(target, "org.freedesktop.DBus.Properties").Get(interface, name)

    def check_ready(self):
        item = self.proxy()
        bus.add_signal_receiver(lambda *a: self.signals.add("NewTitle"), signal_name="NewTitle", dbus_interface=ITEM, bus_name=self.service)
        bus.add_signal_receiver(lambda *a: self.signals.add("NewIcon"), signal_name="NewIcon", dbus_interface=ITEM, bus_name=self.service)
        bus.add_signal_receiver(lambda *a: self.signals.add("NewToolTip"), signal_name="NewToolTip", dbus_interface=ITEM, bus_name=self.service)
        bus.add_signal_receiver(lambda *a: self.signals.add("NewStatus"), signal_name="NewStatus", dbus_interface=ITEM, bus_name=self.service)
        bus.add_signal_receiver(lambda *a: self.signals.add("Props"), signal_name="PropertiesChanged", dbus_interface="org.freedesktop.DBus.Properties", path="/StatusNotifierItem")
        bus.add_signal_receiver(self.on_layout_updated, signal_name="LayoutUpdated", dbus_interface=MENU, path="/MenuBar", bus_name=self.service)
        title = str(self.prop(item, ITEM, "Title"))
        icon = str(self.prop(item, ITEM, "IconName"))
        status = str(self.prop(item, ITEM, "Status"))
        ident = str(self.prop(item, ITEM, "Id"))
        menu_path = str(self.prop(item, ITEM, "Menu"))
        log("initial:%s|%s|%s|%s|%s" % (title, icon, status, ident, menu_path))
        if title == "Initial" and icon == "icon1" and status == "Active" and menu_path == "/MenuBar":
            log("OK initial")
        else:
            log("FAIL initial")
        log("ready-for-update")
        GLib.timeout_add(100, self.wait_updated, 0)

    def on_layout_updated(self, revision, parent):
        self.layout_revision = int(revision)
        log("layout-updated:%d:%d" % (int(revision), int(parent)))

    def wait_updated(self, attempts):
        item = self.proxy()
        title = str(self.prop(item, ITEM, "Title"))
        if title != "Updated" and attempts < 50:
            return True
        icon = str(self.prop(item, ITEM, "IconName"))
        status = str(self.prop(item, ITEM, "Status"))
        tip = self.prop(item, ITEM, "ToolTip")
        log("updated:%s|%s|%s|%s" % (title, icon, status, str(tip[2]) + ":" + str(tip[3])))
        needed = {"NewTitle", "NewIcon", "NewToolTip", "NewStatus", "Props"}
        missing = needed - self.signals
        if title == "Updated" and icon == "icon2" and status == "NeedsAttention" and not missing:
            log("OK updated")
        else:
            log("FAIL updated missing=" + ",".join(sorted(missing)))
        self.menu_tests(item)
        return False

    def menu_tests(self, item):
        menu = self.menu()
        revision, layout = menu.GetLayout(dbus.Int32(0), dbus.Int32(-1), dbus.Array([], signature="s"))
        root_id, root_props, children = layout
        labels = [str(child[1].get("label", "")) for child in children]
        types = [str(child[1].get("type", "")) for child in children]
        if root_id == 0 and len(children) == 4 and labels[0] == "Open" and types[1] == "separator":
            log("OK layout")
        else:
            log("FAIL layout " + str(labels) + " " + str(types))
        first_id = int(children[0][0])
        open_id = first_id
        sep_id = int(children[1][0])
        check_id = int(children[2][0])
        off_id = int(children[3][0])
        check_id_props = children[2][1]
        off_props = children[3][1]
        if (str(check_id_props.get("toggle-type")) == "checkmark" and int(check_id_props.get("toggle-state")) == 1
                and not bool(off_props.get("enabled"))):
            log("OK item-props")
        else:
            log("FAIL item-props")
        _, shallow = menu.GetLayout(dbus.Int32(0), dbus.Int32(1), dbus.Array(["label"], signature="s"))
        child_keys = [set(c[1].keys()) for c in shallow[2]]
        if len(shallow[2]) == 4 and all(keys <= {"label"} for keys in child_keys):
            log("OK depth-filter")
        else:
            log("FAIL depth-filter")
        label = str(menu.GetProperty(dbus.Int32(open_id), "label"))
        group = menu.GetGroupProperties(dbus.Array([open_id, sep_id], signature="i"), dbus.Array(["label", "type"], signature="s"))
        if label == "Open" and len(group) == 2:
            log("OK properties")
        else:
            log("FAIL properties")
        need_update = bool(menu.AboutToShow(dbus.Int32(0)))
        menu.Event(dbus.Int32(open_id), "clicked", dbus.String("", variant_level=1), dbus.UInt32(0))
        event_a = dbus.Struct((dbus.Int32(check_id), "clicked", dbus.String("", variant_level=1), dbus.UInt32(0)), signature="isvu")
        event_b = dbus.Struct((dbus.Int32(999), "clicked", dbus.String("", variant_level=1), dbus.UInt32(0)), signature="isvu")
        errors = menu.EventGroup(dbus.Array([event_a, event_b], signature="(isvu)"))
        if not need_update and list(errors) == [999]:
            log("OK event")
        else:
            log("FAIL event " + str(errors))
        item_iface = dbus.Interface(item, ITEM)
        item_iface.ProvideXdgActivationToken("token-42")
        item_iface.Activate(dbus.Int32(55), dbus.Int32(66))
        item_iface.ProvideXdgActivationToken("token-43")
        item_iface.SecondaryActivate(dbus.Int32(1), dbus.Int32(2))
        item_iface.ProvideXdgActivationToken("token-44")
        item_iface.ContextMenu(dbus.Int32(7), dbus.Int32(8))
        item_iface.Scroll(dbus.Int32(3), "vertical")
        log("host-done")
        GLib.timeout_add(100, self.wait_removed, 0)

    def wait_removed(self, attempts):
        has_owner = bool(bus.call_blocking("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "NameHasOwner", "s", (self.service,)))
        if has_owner and attempts < 50:
            return True
        if self.layout_revision is not None and self.layout_revision >= 2:
            log("OK layout-updated")
        else:
            log("FAIL layout-updated")
        log("removed" if not has_owner else "FAIL removed")
        main_loop.quit()
        return False

watcher = Watcher()
name = dbus.service.BusName(WATCHER, bus)
log("watcher-ready")
main_loop.run()
