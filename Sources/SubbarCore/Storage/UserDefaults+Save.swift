import Foundation

extension UserDefaults {
    public func save(_ value: Any?, forKey key: String) {
        set(value, forKey: key)
        #if os(Linux)
        synchronize()
        #endif
    }
}
