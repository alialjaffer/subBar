import CGtk

@MainActor
func inputSignal(
    _ object: UnsafeMutableRawPointer,
    _ name: String,
    _ handler: @escaping @MainActor (UnsafeMutableRawPointer?) -> Void
) {
    connectClosure(object, name) { _, params in
        handler(params)
    }
}

@MainActor
func inputSignalReturning(
    _ object: UnsafeMutableRawPointer,
    _ name: String,
    _ handler: @escaping @MainActor (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void
) {
    connectClosure(object, name) { returnValue, params in
        handler(returnValue, params)
    }
}

func inputValue(_ params: UnsafeMutableRawPointer?, _ index: Int) -> UnsafeMutablePointer<GValue>? {
    params?.advanced(by: index * MemoryLayout<GValue>.stride).assumingMemoryBound(to: GValue.self)
}

@MainActor
func inputReturn(_ returnValue: UnsafeMutableRawPointer?, _ value: Bool) {
    if let returnValue {
        gtkkit_return_boolean(returnValue, value ? 1 : 0)
    }
}
