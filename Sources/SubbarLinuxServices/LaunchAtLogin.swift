import Foundation
#if canImport(Glibc)
import Glibc
#endif

public struct LaunchAtLogin: Sendable {
    public static let fileName = "com.subbar.app.desktop"
    public static let backgroundFlag = "--background"

    public let autostartFolder: URL
    public let executable: URL

    public init(
        autostartFolder: URL = LaunchAtLogin.defaultFolder,
        executable: URL = AppFolder.current.url.appending(path: "subbar")
    ) {
        self.autostartFolder = autostartFolder.standardizedFileURL
        self.executable = executable.standardizedFileURL
    }

    public static var defaultFolder: URL {
        let environment = ProcessInfo.processInfo.environment
        if let config = environment["XDG_CONFIG_HOME"], !config.isEmpty {
            return URL(filePath: config).appending(path: "autostart")
        }
        return URL(filePath: NSHomeDirectory()).appending(path: ".config/autostart")
    }

    public var file: URL {
        autostartFolder.appending(path: Self.fileName)
    }

    public var isEnabled: Bool {
        guard let text = try? String(contentsOf: file, encoding: .utf8) else { return false }
        let lines = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        return !lines.contains("Hidden=true") && !lines.contains("X-GNOME-Autostart-enabled=false")
    }

    public func set(_ enabled: Bool) throws {
        let manager = FileManager.default
        if enabled {
            try manager.createDirectory(at: autostartFolder, withIntermediateDirectories: true)
            let data = Data(desktopEntry.utf8)
            let temporary = autostartFolder.appending(path: ".\(UUID().uuidString)")
            try data.write(to: temporary, options: .atomic)
            if rename(temporary.path, file.path) != 0 {
                try? manager.removeItem(at: temporary)
                throw CocoaError(.fileWriteUnknown)
            }
        } else if manager.fileExists(atPath: file.path) {
            try manager.removeItem(at: file)
        }
    }

    private var desktopEntry: String {
        """
        [Desktop Entry]
        Type=Application
        Name=subBar
        Comment=Subscriptions on a calendar
        Exec=\(Self.quote(executable.path)) \(Self.backgroundFlag)
        Icon=com.subbar.app
        Terminal=false
        X-GNOME-Autostart-enabled=true

        """
    }

    private static func quote(_ path: String) -> String {
        let escaped = path
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "`", with: "\\`")
            .replacingOccurrences(of: "$", with: "\\$")
            .replacingOccurrences(of: "%", with: "%%")
        return "\"\(escaped)\""
    }
}
