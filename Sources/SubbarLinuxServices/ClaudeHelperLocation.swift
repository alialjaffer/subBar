import Foundation
import SubbarCore

public struct ClaudeHelperLocation: Sendable {
    public let url: URL

    public init(appFolder: URL) {
        self.url = appFolder.standardizedFileURL.appending(path: ClaudeCodeInstall.helperName)
    }

    public init(appFolder: AppFolder) {
        self.init(appFolder: appFolder.url)
    }

    public var isAvailable: Bool {
        FileManager.default.isExecutableFile(atPath: url.path)
    }

    public func updateInstalledCopy(support: URL = .subbarSupport) {
        guard isAvailable else { return }
        try? ClaudeCodeInstall.updateInstalledHelper(from: url, support: support)
    }
}
