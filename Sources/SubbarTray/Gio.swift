import CGio

struct VariantPointer: @unchecked Sendable {
    let pointer: OpaquePointer
}

struct OptionalPointer: @unchecked Sendable {
    let pointer: OpaquePointer?
}

final class CallbackBox<T> {
    let value: T
    init(_ value: T) { self.value = value }
}

func releaseBox(_ pointer: UnsafeMutableRawPointer?) {
    guard let pointer else { return }
    Unmanaged<AnyObject>.fromOpaque(pointer).release()
}

func retainBox<T>(_ value: T) -> UnsafeMutableRawPointer {
    Unmanaged.passRetained(CallbackBox(value)).toOpaque()
}

func boxValue<T>(_ type: T.Type, from pointer: UnsafeMutableRawPointer) -> T {
    Unmanaged<CallbackBox<T>>.fromOpaque(pointer).takeUnretainedValue().value
}

func makeTuple(_ children: [OpaquePointer]) -> OpaquePointer {
    var values = children
    return values.withUnsafeMutableBufferPointer { buffer in
        var pointers = buffer.map { Optional($0) }
        return pointers.withUnsafeMutableBufferPointer { pointerBuffer in
            g_variant_new_tuple(pointerBuffer.baseAddress, gsize(pointerBuffer.count))!
        }
    }
}

func makeStringArray(_ strings: [String]) -> OpaquePointer {
    let type = g_variant_type_new("as")!
    defer { g_variant_type_free(type) }
    var builder = GVariantBuilder()
    g_variant_builder_init(&builder, type)
    for string in strings {
        g_variant_builder_add_value(&builder, g_variant_new_string(string))
    }
    return g_variant_builder_end(&builder)
}

func makeDict(_ entries: [(String, OpaquePointer)]) -> OpaquePointer {
    let type = g_variant_type_new("a{sv}")!
    defer { g_variant_type_free(type) }
    var builder = GVariantBuilder()
    g_variant_builder_init(&builder, type)
    for (key, value) in entries {
        let entry = g_variant_new_dict_entry(g_variant_new_string(key), g_variant_new_variant(value))
        g_variant_builder_add_value(&builder, entry)
    }
    return g_variant_builder_end(&builder)
}

func makePixmaps() -> OpaquePointer {
    let type = g_variant_type_new("a(iiay)")!
    defer { g_variant_type_free(type) }
    var builder = GVariantBuilder()
    g_variant_builder_init(&builder, type)
    return g_variant_builder_end(&builder)
}

func makeTooltip(iconName: String, title: String, description: String) -> OpaquePointer {
    makeTuple([
        g_variant_new_string(iconName),
        makePixmaps(),
        g_variant_new_string(title),
        g_variant_new_string(description),
    ])
}

func childVariant(_ variant: OpaquePointer, _ index: Int) -> OpaquePointer {
    g_variant_get_child_value(variant, gsize(index))!
}

func childInt32(_ variant: OpaquePointer, _ index: Int) -> Int32 {
    let child = childVariant(variant, index)
    defer { g_variant_unref(child) }
    return g_variant_get_int32(child)
}

func childUInt32(_ variant: OpaquePointer, _ index: Int) -> UInt32 {
    let child = childVariant(variant, index)
    defer { g_variant_unref(child) }
    return g_variant_get_uint32(child)
}

func childString(_ variant: OpaquePointer, _ index: Int) -> String {
    let child = childVariant(variant, index)
    defer { g_variant_unref(child) }
    return stringValue(child)
}

func stringValue(_ variant: OpaquePointer) -> String {
    let pointer = g_variant_get_string(variant, nil)
    return pointer.map { String(cString: $0) } ?? ""
}

func stringArray(_ variant: OpaquePointer) -> [String] {
    let count = Int(g_variant_n_children(variant))
    var result: [String] = []
    result.reserveCapacity(count)
    for index in 0..<count {
        let child = g_variant_get_child_value(variant, gsize(index))
        if let child {
            result.append(stringValue(child))
            g_variant_unref(child)
        }
    }
    return result
}

func emitSignal(connection: OpaquePointer, path: String, interface: String, name: String, parameters: OpaquePointer?) {
    var error: UnsafeMutablePointer<GError>?
    g_dbus_connection_emit_signal(connection, nil, path, interface, name, parameters, &error)
    if let error { g_error_free(error) }
}

func emitPropertiesChanged(connection: OpaquePointer, path: String, interface: String, changed: [(String, OpaquePointer)]) {
    let parameters = makeTuple([
        g_variant_new_string(interface),
        makeDict(changed),
        makeStringArray([]),
    ])
    emitSignal(connection: connection, path: path, interface: "org.freedesktop.DBus.Properties", name: "PropertiesChanged", parameters: parameters)
}

func makeBool(_ value: Bool) -> OpaquePointer {
    g_variant_new_boolean(value ? 1 : 0)
}

func makeInt32Array(_ values: [Int32]) -> OpaquePointer {
    let type = g_variant_type_new("ai")!
    defer { g_variant_type_free(type) }
    var builder = GVariantBuilder()
    g_variant_builder_init(&builder, type)
    for value in values {
        g_variant_builder_add_value(&builder, g_variant_new_int32(value))
    }
    return g_variant_builder_end(&builder)
}

func makeVariantArray(_ values: [OpaquePointer]) -> OpaquePointer {
    let type = g_variant_type_new("av")!
    defer { g_variant_type_free(type) }
    var builder = GVariantBuilder()
    g_variant_builder_init(&builder, type)
    for value in values {
        g_variant_builder_add_value(&builder, g_variant_new_variant(value))
    }
    return g_variant_builder_end(&builder)
}

func int32Array(_ variant: OpaquePointer) -> [Int32] {
    let count = Int(g_variant_n_children(variant))
    var result: [Int32] = []
    for index in 0..<count {
        let child = g_variant_get_child_value(variant, gsize(index))
        if let child {
            result.append(g_variant_get_int32(child))
            g_variant_unref(child)
        }
    }
    return result
}
