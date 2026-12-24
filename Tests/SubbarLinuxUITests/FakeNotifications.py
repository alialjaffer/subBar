import json
import os
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

NAME = "org.freedesktop.Notifications"
PATH = "/org/freedesktop/Notifications"
LOG = sys.argv[1]
CLICKS = os.environ.get("FAKE_CLICK") == "1"


def record(entry):
    with open(LOG, "a") as file:
        file.write(json.dumps(entry) + "\n")


class Notifications(dbus.service.Object):
    def __init__(self, bus, name):
        super().__init__(bus, PATH)
        self.name = name
        self.next_id = 1

    @dbus.service.method(NAME, in_signature="", out_signature="as")
    def GetCapabilities(self):
        return ["body", "actions"]

    @dbus.service.method(NAME, in_signature="", out_signature="ssss")
    def GetServerInformation(self):
        return ["subbar-fake", "subbar", "1.0", "1.2"]

    @dbus.service.method(NAME, in_signature="susssasa{sv}i", out_signature="u")
    def Notify(self, app_name, replaces_id, icon, summary, body, actions, hints, timeout):
        notification = self.next_id
        self.next_id += 1
        record({
            "id": notification,
            "app": str(app_name),
            "icon": str(icon),
            "summary": str(summary),
            "body": str(body),
            "actions": [str(action) for action in actions],
            "has_image_path": "image-path" in hints,
            "has_image_data": "image-data" in hints,
        })
        if CLICKS and actions:
            GLib.timeout_add(300, self.click, notification)
        return dbus.UInt32(notification)

    @dbus.service.method(NAME, in_signature="u", out_signature="")
    def CloseNotification(self, notification):
        record({"closed": int(notification)})

    @dbus.service.signal(NAME, signature="us")
    def ActionInvoked(self, notification, key):
        pass

    def click(self, notification):
        self.ActionInvoked(dbus.UInt32(notification), "default")
        return False


dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName(NAME, bus)
service = Notifications(bus, name)
record({"ready": True})
GLib.MainLoop().run()
