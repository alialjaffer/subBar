import sys
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
from gi.repository import Gdk, GLib, Gtk


def label(text, classes=(), xalign=0.0, hexpand=False):
    widget = Gtk.Label(label=text)
    widget.set_xalign(xalign)
    widget.set_hexpand(hexpand)
    for name in classes:
        widget.add_css_class(name)
    return widget


def box(orientation, spacing=0, classes=()):
    widget = Gtk.Box(orientation=orientation, spacing=spacing)
    for name in classes:
        widget.add_css_class(name)
    return widget


def margin(widget, top=0, bottom=0, start=0, end=0):
    widget.set_margin_top(top)
    widget.set_margin_bottom(bottom)
    widget.set_margin_start(start)
    widget.set_margin_end(end)
    return widget


def icon_button(icon, extra=()):
    image = Gtk.Image.new_from_icon_name(icon)
    image.set_pixel_size(14)
    button = Gtk.Button()
    button.set_child(image)
    button.add_css_class("button-icon")
    for name in extra:
        button.add_css_class(name)
    return button


def button(text, classes=(), extra=()):
    widget = Gtk.Button()
    widget.set_child(label(text, ()))
    for name in classes:
        widget.add_css_class(name)
    for name in extra:
        widget.add_css_class(name)
    return widget


def header():
    row = box(Gtk.Orientation.HORIZONTAL, 6)
    row.append(icon_button("subbar-plus-symbolic"))
    row.append(icon_button("subbar-paintpalette-symbolic"))
    spacer = box(Gtk.Orientation.HORIZONTAL)
    spacer.set_hexpand(True)
    row.append(spacer)
    row.append(icon_button("subbar-chart-bar-xaxis-symbolic"))
    row.append(icon_button("subbar-list-bullet-symbolic"))
    row.append(icon_button("subbar-gearshape-symbolic"))
    return margin(row, top=14, start=16, end=16)


def calendar_card():
    card = box(Gtk.Orientation.VERTICAL, 8, ("card",))
    margin(card, top=12, bottom=12, start=14, end=14)
    bar = box(Gtk.Orientation.HORIZONTAL, 5)
    title = label("December", ("title-16",))
    year = label("2026", ("title-16", "muted"))
    bar.append(title)
    bar.append(year)
    spacer = box(Gtk.Orientation.HORIZONTAL)
    spacer.set_hexpand(True)
    bar.append(spacer)
    bar.append(icon_button("subbar-chevron-left-symbolic"))
    bar.append(icon_button("subbar-chevron-right-symbolic"))
    card.append(bar)
    weekdays = box(Gtk.Orientation.HORIZONTAL, 0)
    for day in ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]:
        cell = label(day, ("text-10-5-medium", "muted"), xalign=0.5, hexpand=True)
        weekdays.append(cell)
    card.append(weekdays)
    days = [
        [("30", ["outside"]), ("1", []), ("2", []), ("3", []), ("4", []), ("5", []), ("6", [])],
        [("7", []), ("8", []), ("9", []), ("10", []), ("11", []), ("12", []), ("13", [])],
        [("14", []), ("15", []), ("16", []), ("17", []), ("18", ["today"]), ("19", []), ("20", [])],
        [("21", []), ("22", []), ("23", []), ("24", []), ("25", []), ("26", []), ("27", [])],
        [("28", []), ("29", []), ("30", []), ("31", []), ("1", ["outside"]), ("2", ["outside"]), ("3", ["outside"])],
    ]
    grid = box(Gtk.Orientation.VERTICAL, 2)
    for week in days:
        row = box(Gtk.Orientation.HORIZONTAL, 0)
        for text, classes in week:
            cell = Gtk.Button()
            cell.set_child(label(text, (), xalign=0.5))
            cell.add_css_class("day-cell")
            for name in classes:
                cell.add_css_class(name)
            cell.set_halign(Gtk.Align.CENTER)
            cell.set_valign(Gtk.Align.CENTER)
            holder = box(Gtk.Orientation.HORIZONTAL, 0)
            holder.set_hexpand(True)
            holder.append(cell)
            row.append(holder)
        grid.append(row)
    card.append(margin(grid, top=4))
    badge_row = box(Gtk.Orientation.HORIZONTAL, 8)
    badge = label("18", ("day-badge", "inverted"))
    badge_row.append(label("Day badge", ("text-11", "secondary")))
    badge_row.append(badge)
    drop = label("Drop target", ("text-11", "secondary"))
    drop.add_css_class("day-cell")
    drop.add_css_class("drop-target")
    badge_row.append(drop)
    card.append(badge_row)
    return card


def meter_row(title, good, warning, critical):
    section = box(Gtk.Orientation.VERTICAL, 6)
    head = box(Gtk.Orientation.HORIZONTAL, 0)
    head.append(label(title, ("figure-13",), hexpand=True))
    head.append(label("Remaining", ("text-11-medium", "secondary")))
    section.append(head)
    for caption, color, fraction in [("5-hour", "good", 0.62), ("Weekly", "warning", 0.29), ("Monthly", "critical", 0.09)]:
        row = box(Gtk.Orientation.VERTICAL, 3)
        labels = box(Gtk.Orientation.HORIZONTAL, 0)
        labels.append(label(caption, ("text-10-5", "secondary"), hexpand=True))
        labels.append(label(f"{int(fraction * 100)}%", ("figure-10-5",)))
        row.append(labels)
        trough = box(Gtk.Orientation.HORIZONTAL, 0, ("meter-trough",))
        fill = box(Gtk.Orientation.HORIZONTAL, 0, ("meter-fill", color))
        fill.set_size_request(int(200 * fraction), -1)
        trough.append(fill)
        row.append(trough)
        row.append(label("Resets in 2h", ("text-9", "muted")))
        section.append(row)
    return section


def main_panel():
    panel = box(Gtk.Orientation.VERTICAL, 0, ("subbar-root",))
    panel.set_size_request(360, -1)
    panel.append(header())
    balance = box(Gtk.Orientation.VERTICAL, 2)
    balance.append(label("$176.43", ("title-42",), xalign=0.5, hexpand=True))
    balance.append(label("Left of $234.39 in December", ("text-12", "secondary"), xalign=0.5, hexpand=True))
    panel.append(margin(balance, top=12, start=22, end=22))
    panel.append(margin(calendar_card(), top=12, start=22, end=22))
    limits = box(Gtk.Orientation.VERTICAL, 6)
    limits.append(meter_row("AI limits", "good", "warning", "critical"))
    panel.append(margin(limits, top=16, start=22, end=22))
    rows = box(Gtk.Orientation.VERTICAL, 2)
    for name, detail, price in [("Apple TV", "Tomorrow", "$9.99"), ("Spotify", "Fri, Dec 12", "$11.99")]:
        row = box(Gtk.Orientation.HORIZONTAL, 10, ("list-row",))
        tile = box(Gtk.Orientation.HORIZONTAL, 0)
        tile.set_size_request(30, 30)
        tile.append(label(name[:1], ("title-15",), xalign=0.5, hexpand=True))
        row.append(tile)
        text = box(Gtk.Orientation.VERTICAL, 1)
        text.append(label(name, ("text-13-semibold",)))
        text.append(label(detail, ("text-11", "secondary")))
        row.append(text)
        spacer = box(Gtk.Orientation.HORIZONTAL)
        spacer.set_hexpand(True)
        row.append(spacer)
        row.append(label(price, ("figure-13",)))
        rows.append(row)
    panel.append(margin(rows, top=8, start=14, end=14))
    buttons = box(Gtk.Orientation.HORIZONTAL, 8)
    buttons.append(button("Add subscription", ("button-primary",)))
    buttons.append(button("Examples", ("button-secondary",)))
    panel.append(margin(buttons, top=12, start=22, end=22))
    more = box(Gtk.Orientation.HORIZONTAL, 8)
    more.append(button("Pill", ("button-pill",)))
    more.append(button("Delete", ("button-danger",)))
    more.append(icon_button("subbar-plus-symbolic"))
    panel.append(margin(more, top=6, start=22, end=22))
    banner = box(Gtk.Orientation.HORIZONTAL, 8, ("banner",))
    icon = Gtk.Image.new_from_icon_name("subbar-warning-symbolic")
    icon.set_pixel_size(14)
    icon.add_css_class("banner-icon")
    banner.append(icon)
    banner.append(label("Could not read the file", ("text-11",), hexpand=True))
    banner.append(icon_button("subbar-xmark-symbolic", ("banner-dismiss",)))
    panel.append(margin(banner, bottom=14, start=22, end=22))
    return panel


def settings_panel():
    panel = box(Gtk.Orientation.VERTICAL, 12, ("side-panel",))
    panel.set_size_request(252, -1)
    margin(panel, top=14, bottom=14, start=14, end=14)
    head = box(Gtk.Orientation.HORIZONTAL, 6)
    head.append(label("Settings", ("title-15",), hexpand=True))
    head.append(icon_button("subbar-xmark-symbolic"))
    panel.append(head)
    panel.append(label("Theme name", ("text-11-5", "secondary")))
    entry = Gtk.Entry()
    entry.set_text("Harbour")
    entry.add_css_class("field")
    panel.append(entry)
    panel.append(label("Week starts on", ("text-11-5", "secondary")))
    segmented = box(Gtk.Orientation.HORIZONTAL, 0, ("segmented",))
    for text in ["Sun", "Mon", "Tue"]:
        seg = button(text, ("text-12-medium",))
        if text == "Mon":
            seg.add_css_class("selected")
        seg.set_hexpand(True)
        segmented.append(seg)
    panel.append(segmented)
    toggles = box(Gtk.Orientation.VERTICAL, 8)
    for title, active in [("Show upcoming", True), ("Open at login", False)]:
        row = box(Gtk.Orientation.HORIZONTAL, 0)
        row.append(label(title, ("text-12-5",), hexpand=True))
        switch = Gtk.Switch()
        switch.set_active(active)
        switch.set_halign(Gtk.Align.END)
        row.append(switch)
        toggles.append(row)
    panel.append(toggles)
    panel.append(label("Text size", ("text-11-5", "secondary")))
    scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0.85, 1.15, 0.01)
    scale.set_value(1)
    scale.set_draw_value(False)
    scale.add_css_class("slider")
    panel.append(scale)
    panel.append(label("Main currency", ("text-11-5", "secondary")))
    dropdown = Gtk.DropDown.new_from_strings(["$ USD", "€ EUR"])
    panel.append(dropdown)
    panel.append(label("Background", ("text-11-5", "secondary")))
    chips = box(Gtk.Orientation.HORIZONTAL, 6)
    for title, selected in [("Plain", False), ("Gradient", True), ("Wash", False)]:
        chip = button(title, ("chip",))
        if selected:
            chip.add_css_class("selected")
        chips.append(chip)
    panel.append(chips)
    swatch = box(Gtk.Orientation.VERTICAL, 4, ("theme-swatch",))
    preview = box(Gtk.Orientation.VERTICAL, 6, ("theme-preview",))
    preview.append(label("Subbar", ("title-14",)))
    preview.append(label("Preview", ("text-11", "secondary")))
    swatch.append(preview)
    swatch.append(label("Quick actions", ("text-11", "secondary")))
    panel.append(swatch)
    actions = box(Gtk.Orientation.HORIZONTAL, 6)
    actions.append(button("Add", ("button-pill",)))
    actions.append(button("Save", ("button-primary",)))
    panel.append(actions)
    calendar = box(Gtk.Orientation.VERTICAL, 6, ("calendar-popover",))
    cal_head = box(Gtk.Orientation.HORIZONTAL, 4)
    cal_head.append(label("December 2026", ("text-13-semibold", "calendar-month-label"), hexpand=True))
    cal_head.append(icon_button("subbar-chevron-down-symbolic"))
    calendar.append(cal_head)
    cal_row = box(Gtk.Orientation.HORIZONTAL, 4)
    for text, classes in [("17", []), ("18", ["selected"]), ("19", [])]:
        cell = button(text, ("text-12-medium",), ("day-cell",))
        for name in classes:
            cell.add_css_class(name)
        cal_row.append(cell)
    calendar.append(cal_row)
    panel.append(calendar)
    return panel


ROOT = Path(__file__).resolve().parents[2]


def build(css_path, backdrop):
    provider = Gtk.CssProvider()
    errors = []
    provider.connect(
        "parsing-error", lambda prov, section, error: errors.append(error.message)
    )
    provider.load_from_data(open(css_path, "rb").read())
    if errors:
        print("\n".join(errors), file=sys.stderr)
    Gtk.StyleContext.add_provider_for_display(
        Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
    )
    theme = Gtk.IconTheme.get_for_display(Gdk.Display.get_default())
    theme.add_search_path(str(ROOT / "Resources/linux/icons"))
    window = Gtk.Window()
    window.set_title("Subbar Style Sample")
    window.add_css_class("subbar-window")
    window.add_css_class(backdrop)
    window.set_decorated(False)
    window.set_default_size(612, 860)
    root = box(Gtk.Orientation.HORIZONTAL, 0)
    root.append(main_panel())
    root.append(settings_panel())
    window.set_child(root)
    window.present()


def main():
    Gtk.init()
    build(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "backdrop-wash")
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
