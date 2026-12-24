import Foundation
import SubbarCore

extension ThemeLibrary {
    public static var bundled: ThemeLibrary {
        ThemeLibrary(stockFolder: Bundle.main.bundleURL.appending(path: "Contents/Resources/Themes"))
    }
}
