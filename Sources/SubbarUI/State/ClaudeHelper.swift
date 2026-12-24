import Foundation
import SubbarCore

public enum ClaudeHelper {
    static var bundled: URL {
        Bundle.main.bundleURL.appending(path: "Contents/Helpers/\(ClaudeCodeInstall.helperName)")
    }

    public static func updateInstalledCopy() {
        guard FileManager.default.isExecutableFile(atPath: bundled.path) else { return }
        try? ClaudeCodeInstall.updateInstalledHelper(from: bundled)
    }
}
