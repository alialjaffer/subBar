import CFontconfig
import Foundation

public enum BundledFonts {
    @discardableResult
    public static func register(folder: URL) -> Bool {
        folder.path.withCString { path in
            FcConfigAppFontAddDir(nil, UnsafeRawPointer(path).assumingMemoryBound(to: FcChar8.self)) != 0
        }
    }
}
