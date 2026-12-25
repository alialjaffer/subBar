import Foundation
import SubbarCore

public struct AppFolder: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = URL(filePath: url.path, directoryHint: .notDirectory).standardizedFileURL
    }

    public var themes: URL {
        url.appending(path: "Resources/Themes")
    }

    public var fonts: URL {
        url.appending(path: "Resources/Fonts")
    }

    public var icons: URL {
        url.appending(path: "Resources/linux/icons")
    }

    public var trayIcons: URL {
        icons.appending(path: "hicolor/scalable/actions")
    }

    public var helper: URL {
        ClaudeHelperLocation(appFolder: url).url
    }

    public var buildInfoFile: URL {
        url.appending(path: BuildInfo.fileName)
    }

    public static var current: AppFolder {
        let executable = currentExecutable()
        let folder = resolve(executable: executable)
            ?? executable.deletingLastPathComponent().standardizedFileURL
        return AppFolder(url: folder)
    }

    public static func currentExecutable() -> URL {
        if let path = try? FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe") {
            return URL(filePath: path)
        }
        let path = CommandLine.arguments.first ?? "subbar"
        return URL(fileURLWithPath: path).standardizedFileURL
    }

    public static func resolve(executable: URL, fileManager: FileManager = .default) -> URL? {
        let folder = URL(filePath: executable.standardizedFileURL.deletingLastPathComponent().path, directoryHint: .notDirectory).standardizedFileURL
        if isInstallFolder(folder, fileManager: fileManager) {
            return folder
        }
        return repository(containing: folder, fileManager: fileManager)
    }

    private static func isInstallFolder(_ folder: URL, fileManager: FileManager) -> Bool {
        var isDirectory: ObjCBool = false
        let themes = folder.appending(path: "Resources/Themes")
        return fileManager.fileExists(atPath: themes.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    private static func repository(containing folder: URL, fileManager: FileManager) -> URL? {
        var candidate = folder
        while true {
            let manifest = candidate.appending(path: "Package.swift")
            if fileManager.fileExists(atPath: manifest.path),
               isInstallFolder(candidate, fileManager: fileManager) {
                return URL(filePath: candidate.path, directoryHint: .notDirectory).standardizedFileURL
            }
            let parent = candidate.deletingLastPathComponent()
            if parent.path == candidate.path {
                return nil
            }
            candidate = parent
        }
    }
}
