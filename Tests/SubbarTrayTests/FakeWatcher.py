import sys
import dbus
import dbus.service
import dbus.mainloop.glib
from gi.repository import GLib

log_path = sys.argv[1]
WATCHER = "org.kde.StatusNotifierWatcher"

def log(text):
    with open(log_path, "a") as handle:
        handle.write(text + "\n")
        handle.flush()

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()

class Watcher(dbus.service.Object):
    def __init__(self):
        super().__init__(bus, "/StatusNotifierWatcher")

    @dbus.service.method(WATCHER, in_signature="s", out_signature="")
    def RegisterStatusNotifierItem(self, service):
        log("registered:" + str(service))

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ss", out_signature="v")
    def Get(self, interface, name):
        if name == "IsStatusNotifierHostRegistered":
            return dbus.Boolean(True)
        if name == "ProtocolVersion":
            return dbus.Int32(0)
        if name == "RegisteredStatusNotifierItems":
            return dbus.Array([], signature="s")
        raise dbus.exceptions.DBusException("Unknown property")

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        return {
            "IsStatusNotifierHostRegistered": dbus.Boolean(True),
            "ProtocolVersion": dbus.Int32(0),
            "RegisteredStatusNotifierItems": dbus.Array([], signature="s"),
        }

watcher = Watcher()
name = dbus.service.BusName(WATCHER, bus)
log("watcher-ready")
GLib.MainLoop().run()
