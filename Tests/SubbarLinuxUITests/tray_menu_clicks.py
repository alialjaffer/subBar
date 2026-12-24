import subprocess
import sys
import time

import dbus

ITEM = "org.kde.StatusNotifierItem"
MENU = "com.canonical.dbusmenu"
bus = dbus.SessionBus()
failures = []


def check(name, ok):
    print(("PASS " if ok else "FAIL ") + name, flush=True)
    if not ok:
        failures.append(name)


def registered_item(log_path):
    for line in open(log_path):
        if line.startswith("registered:"):
            return line.split(":", 1)[1].strip()
    raise SystemExit("no tray item registered")


def visible_windows():
    result = subprocess.run(
        ["xdotool", "search", "--onlyvisible", "--name", "^Subbar$"], capture_output=True, text=True)
    return result.stdout.split()


def wait_for(predicate, timeout=6.0):
    end = time.time() + timeout
    while time.time() < end:
        if predicate():
            return True
        time.sleep(0.2)
    return predicate()


def hide_window():
    for window in visible_windows():
        subprocess.run(["xdotool", "windowactivate", "--sync", window], capture_output=True)
        subprocess.run(["xdotool", "key", "alt+F4"], capture_output=True)
    return wait_for(lambda: not visible_windows())


def app_running():
    return subprocess.run(["pgrep", "-x", "subbar"], capture_output=True).returncode == 0


def menu_items(menu):
    labels = {}

    def walk(node):
        item_id, properties, children = node
        if "label" in properties:
            labels[str(properties["label"])] = int(item_id)
        for child in children:
            walk(child)

    _, root = menu.GetLayout(dbus.Int32(0), dbus.Int32(-1), dbus.Array([], signature="s"))
    walk(root)
    return labels


def click(menu, item_id):
    menu.Event(dbus.Int32(item_id), "clicked", dbus.Int32(0, variant_level=1), dbus.UInt32(int(time.time())))


def main():
    log_path = sys.argv[1]
    name = registered_item(log_path)
    item = bus.get_object(name, "/StatusNotifierItem", introspect=False)
    menu_path = str(dbus.Interface(item, "org.freedesktop.DBus.Properties").Get(ITEM, "Menu"))
    menu = dbus.Interface(bus.get_object(name, menu_path, introspect=False), MENU)
    labels = menu_items(menu)
    print("MENU " + ", ".join(sorted(labels)), flush=True)
    for label in ["Open Subbar", "Add subscription", "Quit"]:
        check("menu has " + label, label in labels)
    if failures:
        return 1

    check("window hidden before the first click", hide_window())
    click(menu, labels["Open Subbar"])
    check("Open Subbar shows the window", wait_for(lambda: bool(visible_windows())))
    check("window hidden again", hide_window())
    click(menu, labels["Add subscription"])
    check("Add subscription shows the window", wait_for(lambda: bool(visible_windows())))
    check("window hidden again after add", hide_window())
    check("app still running with the tray", app_running())
    click(menu, labels["Quit"])
    check("Quit ends the app", wait_for(lambda: not app_running()))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
