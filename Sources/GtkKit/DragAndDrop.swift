import CGtk
import Foundation

private func textContentProvider(_ text: String) -> UnsafeMutablePointer<GdkContentProvider>? {
    var value = GValue()
    g_value_init(&value, g_type_from_name("gchararray"))
    g_value_set_string(&value, text)
    defer { g_value_unset(&value) }
    return gdk_content_provider_new_for_value(&value)
}

private func urlsFromFileList(_ list: OpaquePointer?) -> [URL] {
    guard let list, let files = gdk_file_list_get_files(list) else { return [] }
    var result: [URL] = []
    var node: UnsafeMutablePointer<GSList>? = files
    while let current = node {
        if let data = current.pointee.data {
            let file = OpaquePointer(data)
            if let path = g_file_get_path(file) {
                let value = String(cString: path)
                g_free(path)
                result.append(URL(fileURLWithPath: value))
            }
        }
        node = current.pointee.next
    }
    return result
}

public extension Widget {
    @discardableResult
    @MainActor
    func draggable(text: String, preview: Widget? = nil) -> Self {
        let source = gtk_drag_source_new()!
        gtk_drag_source_set_actions(source, GDK_ACTION_COPY)
        if let preview {
            keep(preview)
            let paintable = gtk_widget_paintable_new(preview.pointer)
            gtk_drag_source_set_icon(source, paintable, 0, 0)
            g_object_unref(UnsafeMutableRawPointer(paintable))
        }
        let providerBox = InputBox<String>(text)
        keep(providerBox)
        let prepare: @convention(c) (UnsafeMutableRawPointer?, Double, Double, UnsafeMutableRawPointer?) -> UnsafeMutablePointer<GdkContentProvider>? = { _, _, _, data in
            guard let data else { return nil }
            let box = Unmanaged<InputBox<String>>.fromOpaque(data).takeUnretainedValue()
            return textContentProvider(box.value)
        }
        g_signal_connect_data(UnsafeMutableRawPointer(source), "prepare", unsafeBitCast(prepare, to: GCallback.self), Unmanaged.passUnretained(providerBox).toOpaque(), nil, GConnectFlags(0))
        gtk_widget_add_controller(pointer, source)
        return self
    }

    @discardableResult
    @MainActor
    func dropTarget(accept: @escaping @MainActor (String) -> Void, onHover: (@MainActor (Bool) -> Void)? = nil) -> Self {
        let target = gtk_drop_target_new(g_type_from_name("gchararray"), GDK_ACTION_COPY)!
        let dropBox = InputBox<@MainActor (String) -> Void>(accept)
        keep(dropBox)
        let drop: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Double, Double, UnsafeMutableRawPointer?) -> Int32 = { _, value, _, _, data in
            MainActor.assumeIsolated {
                guard let value, let data else { return }
                let text = g_value_get_string(value.assumingMemoryBound(to: GValue.self)).map { String(cString: $0) }
                if let text {
                    let box = Unmanaged<InputBox<@MainActor (String) -> Void>>.fromOpaque(data).takeUnretainedValue()
                    box.value(text)
                }
            }
            return 1
        }
        g_signal_connect_data(UnsafeMutableRawPointer(target), "drop", unsafeBitCast(drop, to: GCallback.self), Unmanaged.passUnretained(dropBox).toOpaque(), nil, GConnectFlags(0))
        attachHover(UnsafeMutableRawPointer(target), onHover, to: self)
        gtk_widget_add_controller(pointer, target)
        return self
    }

    @discardableResult
    @MainActor
    func fileDropTarget(accept: @escaping @MainActor ([URL]) -> Void, onHover: (@MainActor (Bool) -> Void)? = nil) -> Self {
        let target = gtk_drop_target_new(gdk_file_list_get_type(), GDK_ACTION_COPY)!
        let dropBox = InputBox<@MainActor ([URL]) -> Void>(accept)
        keep(dropBox)
        let drop: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Double, Double, UnsafeMutableRawPointer?) -> Int32 = { _, value, _, _, data in
            MainActor.assumeIsolated {
                guard let value, let data else { return }
                let boxed = g_value_get_boxed(value.assumingMemoryBound(to: GValue.self))
                let urls = urlsFromFileList(boxed.map { OpaquePointer($0) })
                let box = Unmanaged<InputBox<@MainActor ([URL]) -> Void>>.fromOpaque(data).takeUnretainedValue()
                box.value(urls)
            }
            return 1
        }
        g_signal_connect_data(UnsafeMutableRawPointer(target), "drop", unsafeBitCast(drop, to: GCallback.self), Unmanaged.passUnretained(dropBox).toOpaque(), nil, GConnectFlags(0))
        attachHover(UnsafeMutableRawPointer(target), onHover, to: self)
        gtk_widget_add_controller(pointer, target)
        return self
    }
}

@MainActor
private func attachHover(_ target: UnsafeMutableRawPointer, _ onHover: (@MainActor (Bool) -> Void)?, to widget: Widget) {
    guard let onHover else { return }
    let box = InputBox<@MainActor (Bool) -> Void>(onHover)
    widget.keep(box)
    let enter: @convention(c) (UnsafeMutableRawPointer?, Double, Double, UnsafeMutableRawPointer?) -> Int32 = { _, _, _, data in
        MainActor.assumeIsolated {
            guard let data else { return }
            let box = Unmanaged<InputBox<@MainActor (Bool) -> Void>>.fromOpaque(data).takeUnretainedValue()
            box.value(true)
        }
        return Int32(GDK_ACTION_COPY.rawValue)
    }
    g_signal_connect_data(UnsafeMutableRawPointer(target), "enter", unsafeBitCast(enter, to: GCallback.self), Unmanaged.passUnretained(box).toOpaque(), nil, GConnectFlags(0))
    let leave: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void = { _, data in
        MainActor.assumeIsolated {
            guard let data else { return }
            let box = Unmanaged<InputBox<@MainActor (Bool) -> Void>>.fromOpaque(data).takeUnretainedValue()
            box.value(false)
        }
    }
    g_signal_connect_data(UnsafeMutableRawPointer(target), "leave", unsafeBitCast(leave, to: GCallback.self), Unmanaged.passUnretained(box).toOpaque(), nil, GConnectFlags(0))
}
