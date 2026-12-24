import CGtk

private let childTableKey = "gtkkit.children"

@MainActor
final class ChildTable {
    var entries: [UnsafeMutableRawPointer: Widget] = [:]
}

private func childTableFinalize(_ data: UnsafeMutableRawPointer?) {
    guard let data else { return }
    Unmanaged<ChildTable>.fromOpaque(data).release()
}

@MainActor
private func childTable(of parent: UnsafeMutablePointer<GtkWidget>, create: Bool) -> ChildTable? {
    let existing = childTableKey.withCString { gtkkit_get_data(UnsafeMutableRawPointer(parent), $0) }
    if let existing {
        return Unmanaged<ChildTable>.fromOpaque(existing).takeUnretainedValue()
    }
    guard create else { return nil }
    let table = ChildTable()
    childTableKey.withCString {
        gtkkit_set_data_full(
            UnsafeMutableRawPointer(parent),
            $0,
            Unmanaged.passRetained(table).toOpaque(),
            childTableFinalize
        )
    }
    return table
}

@MainActor
func adoptChild(_ child: Widget, into parent: UnsafeMutablePointer<GtkWidget>) {
    childTable(of: parent, create: true)?.entries[UnsafeMutableRawPointer(child.pointer)] = child
}

@MainActor
func disownChild(_ child: UnsafeMutablePointer<GtkWidget>, from parent: UnsafeMutablePointer<GtkWidget>) {
    childTable(of: parent, create: false)?.entries[UnsafeMutableRawPointer(child)] = nil
}

extension Widget {
    public final func adopt(_ child: Widget) {
        adoptChild(child, into: pointer)
    }

    public final func disown(_ child: Widget) {
        disownChild(child.pointer, from: pointer)
    }
}
