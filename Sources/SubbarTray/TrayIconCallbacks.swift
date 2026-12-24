import CGio

func itemMethodCall(_ connection: OpaquePointer?, _ sender: UnsafePointer<CChar>?, _ objectPath: UnsafePointer<CChar>?, _ interfaceName: UnsafePointer<CChar>?, _ methodName: UnsafePointer<CChar>?, _ parameters: OpaquePointer?, _ invocation: OpaquePointer?, _ userData: UnsafeMutableRawPointer?) {
    guard let methodName, let invocation, let userData else { return }
    let icon = boxValue(WeakIconBox.self, from: userData).icon
    let name = String(cString: methodName)
    let params = OptionalPointer(pointer: parameters)
    let inv = OptionalPointer(pointer: invocation)
    MainActor.assumeIsolated { icon?.handleMethod(name: name, parameters: params.pointer, invocation: inv.pointer!) }
}

func itemGetProperty(_ connection: OpaquePointer?, _ sender: UnsafePointer<CChar>?, _ objectPath: UnsafePointer<CChar>?, _ interfaceName: UnsafePointer<CChar>?, _ propertyName: UnsafePointer<CChar>?, _ error: UnsafeMutablePointer<UnsafeMutablePointer<GError>?>?, _ userData: UnsafeMutableRawPointer?) -> OpaquePointer? {
    guard let propertyName, let userData else { return nil }
    let icon = boxValue(WeakIconBox.self, from: userData).icon
    let name = String(cString: propertyName)
    let result: VariantPointer? = MainActor.assumeIsolated {
        icon?.property(named: name).map { VariantPointer(pointer: $0) }
    }
    return result?.pointer
}

func nameAcquired(_ connection: OpaquePointer?, _ name: UnsafePointer<CChar>?, _ userData: UnsafeMutableRawPointer?) {
    guard let userData else { return }
    let icon = boxValue(WeakIconBox.self, from: userData).icon
    MainActor.assumeIsolated { icon?.nameWasAcquired() }
}

func nameLost(_ connection: OpaquePointer?, _ name: UnsafePointer<CChar>?, _ userData: UnsafeMutableRawPointer?) {
    guard let userData else { return }
    let icon = boxValue(WeakIconBox.self, from: userData).icon
    MainActor.assumeIsolated { icon?.nameWasLost() }
}

func watcherOwnerChanged(_ connection: OpaquePointer?, _ sender: UnsafePointer<CChar>?, _ objectPath: UnsafePointer<CChar>?, _ interfaceName: UnsafePointer<CChar>?, _ signalName: UnsafePointer<CChar>?, _ parameters: OpaquePointer?, _ userData: UnsafeMutableRawPointer?) {
    guard let parameters, let userData else { return }
    let icon = boxValue(WeakIconBox.self, from: userData).icon
    _ = childString(parameters, 0)
    let owner = childString(parameters, 2)
    MainActor.assumeIsolated { icon?.watcherNameChanged(to: owner) }
}

func watcherSignalChanged(_ connection: OpaquePointer?, _ sender: UnsafePointer<CChar>?, _ objectPath: UnsafePointer<CChar>?, _ interfaceName: UnsafePointer<CChar>?, _ signalName: UnsafePointer<CChar>?, _ parameters: OpaquePointer?, _ userData: UnsafeMutableRawPointer?) {
    guard let userData else { return }
    let icon = boxValue(WeakIconBox.self, from: userData).icon
    MainActor.assumeIsolated { icon?.watcherChanged() }
}

func refreshIdleCallback(_ userData: UnsafeMutableRawPointer?) -> Int32 {
    guard let userData else { return 0 }
    let icon = boxValue(WeakIconBox.self, from: userData).icon
    MainActor.assumeIsolated { icon?.watcherRefreshNow() }
    return 0
}
