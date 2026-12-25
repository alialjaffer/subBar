import CGtk
import Foundation

private func textContentProvider(_ text: String) -> UnsafeMutablePointer<GdkContentProvider>? {
    var value = GValue()
    g_value_init(&value, g_type_from_name("gchararray"))
    g_value_set_string(&value, text)
    defer { g_value_unset(&value) }
    return gdk_content_provider_new_for_value(&value)
}

private func droppedValue(_ params: UnsafeMutableRawPointer?) -> UnsafeMutablePointer<GValue>? {
    guard let wrapper = inputValue(params, 1), let boxed = g_value_get_boxed(wrapper) else { return nil }
    return boxed.assumingMemoryBound(to: GValue.self)
}

private func urlsFromFileList(_ list: OpaquePointer?) -> [URL] {
    guard let list, let files = gdk_file_list_get_files(list) else { return [] }
    var result: [URL] = []
    var node: UnsafeMutablePointer<GSList>? = files
    while let current = node {
        if let data = current.pointee.data, let path = g_file_get_path(OpaquePointer(data)) {
            result.append(URL(fileURLWithPath: String(cString: path)))
            g_free(path)
        }
        node = current.pointee.next
    }
    return result
}

public extension Widget {
    @discardableResult
    @MainActor
    func draggable(text: String, preview: (@MainActor () -> Widget)? = nil) -> Self {
        let source = gtk_drag_source_new()!
        gtk_drag_source_set_actions(source, GDK_ACTION_COPY)
        let sourcePointer = UnsafeMutableRawPointer(source)
        if let preview {
            inputSignal(sourcePointer, "drag-begin") { params in
                guard let drag = gtkkit_param_object(params, 1),
                      let icon = gtk_drag_icon_get_for_drag(OpaquePointer(drag))
                else { return }
                let content = preview()
                adoptChild(content, into: icon)
                gtk_drag_icon_set_child(OpaquePointer(icon), content.pointer)
            }
        }
        inputSignalReturning(sourcePointer, "prepare") { [text] returnValue, _ in
            guard let returnValue, let provider = textContentProvider(text) else { return }
            g_value_take_object(returnValue.assumingMemoryBound(to: GValue.self), provider)
        }
        gtk_widget_add_controller(pointer, source)
        return self
    }

    @discardableResult
    @MainActor
    func dropTarget(accept: @escaping @MainActor (String) -> Void, onHover: (@MainActor (Bool) -> Void)? = nil) -> Self {
        let target = gtk_drop_target_new(g_type_from_name("gchararray"), GDK_ACTION_COPY)!
        let targetPointer = UnsafeMutableRawPointer(target)
        inputSignalReturning(targetPointer, "drop") { [accept] returnValue, params in
            guard let value = droppedValue(params),
                  g_type_check_value_holds(value, g_type_from_name("gchararray")) != 0,
                  let text = g_value_get_string(value) else { return }
            accept(String(cString: text))
            inputReturn(returnValue, true)
        }
        attachHover(targetPointer, onHover, to: self)
        gtk_widget_add_controller(pointer, target)
        return self
    }

    @discardableResult
    @MainActor
    func fileDropTarget(accept: @escaping @MainActor ([URL]) -> Void, onHover: (@MainActor (Bool) -> Void)? = nil) -> Self {
        let target = gtk_drop_target_new(gdk_file_list_get_type(), GDK_ACTION_COPY)!
        let targetPointer = UnsafeMutableRawPointer(target)
        inputSignalReturning(targetPointer, "drop") { [accept] returnValue, params in
            guard let value = droppedValue(params),
                  g_type_check_value_holds(value, gdk_file_list_get_type()) != 0 else { return }
            let boxed = g_value_get_boxed(value)
            accept(urlsFromFileList(boxed.map { OpaquePointer($0) }))
            inputReturn(returnValue, true)
        }
        attachHover(targetPointer, onHover, to: self)
        gtk_widget_add_controller(pointer, target)
        return self
    }
}

@MainActor
private func attachHover(_ target: UnsafeMutableRawPointer, _ onHover: (@MainActor (Bool) -> Void)?, to widget: Widget) {
    guard let onHover else { return }
    inputSignalReturning(target, "enter") { returnValue, _ in
        if let returnValue {
            g_value_set_flags(returnValue.assumingMemoryBound(to: GValue.self), GDK_ACTION_COPY.rawValue)
        }
        onHover(true)
    }
    inputSignal(target, "leave") { _ in
        onHover(false)
    }
}
