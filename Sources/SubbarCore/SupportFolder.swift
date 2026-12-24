import Foundation

extension URL {
    public static var subbarSupport: URL {
        .applicationSupportDirectory.appending(path: "Subbar")
    }
}
