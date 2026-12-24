import Foundation

extension URL {
    public static var subbarSupport: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "Subbar")
    }
}
