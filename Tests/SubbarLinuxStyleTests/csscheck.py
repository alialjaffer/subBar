import sys
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
from gi.repository import GLib, Gtk


def check(path):
    provider = Gtk.CssProvider()
    errors = []

    def on_error(prov, section, error):
        location = section.get_start_location()
        errors.append(
            f"{path.name}:{location.lines}:{location.line_chars}: {error.message}"
        )

    provider.connect("parsing-error", on_error)
    provider.load_from_data(path.read_bytes())
    return errors


def main():
    messages = []
    warnings = []
    GLib.log_set_handler(
        "Gtk",
        GLib.LogLevelFlags.LEVEL_WARNING
        | GLib.LogLevelFlags.LEVEL_CRITICAL
        | GLib.LogLevelFlags.LEVEL_MESSAGE,
        lambda domain, level, message, user_data: warnings.append(message) or True,
        None,
    )
    files = sorted(Path(sys.argv[1]).glob("*.css"))
    for file in files:
        messages.extend(check(file))
    if warnings:
        messages.extend(f"log: {message}" for message in warnings)
    if messages:
        print("\n".join(messages))
        return 1
    print(f"ok {len(files)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
