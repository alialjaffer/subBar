import Foundation
import SubbarCore
import Testing
@testable import SubbarLinuxServices

@Suite final class ServicesTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "subbar-services-" + UUID().uuidString)

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    private func folder(_ path: String) throws -> URL {
        let url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func findsInstalledFolderFromExecutable() throws {
        let app = try folder("lib/subbar")
        _ = try folder("lib/subbar/Resources/Themes")
        let executable = app.appending(path: "subbar")
        #expect(AppFolder.resolve(executable: executable) == app.standardizedFileURL)
    }

    @Test func fallsBackToRepositoryFromBuildOutput() throws {
        let repo = try folder("repo with space")
        _ = try folder("repo with space/Resources/Themes")
        try Data().write(to: repo.appending(path: "Package.swift"))
        let executable = try folder("repo with space/.build/x86_64-unknown-linux-gnu/release")
            .appending(path: "subbar")
        #expect(AppFolder.resolve(executable: executable) == repo.standardizedFileURL)
    }

    @Test func exposesThemesFontsAndHelper() {
        let folder = AppFolder(url: root.appending(path: "my app"))
        #expect(folder.themes.path.hasSuffix("my app/Resources/Themes"))
        #expect(folder.fonts.path.hasSuffix("my app/Resources/Fonts"))
        #expect(folder.helper.path.hasSuffix("my app/subbar-statusline"))
        #expect(ClaudeHelperLocation(appFolder: folder).url == folder.helper)
    }

    @Test func readsAndWritesBuildInfo() throws {
        let app = try folder("install")
        let info = BuildInfo(folder: "/tmp/source repo", commit: "abc123")
        try info.write(to: app)
        let loaded = try #require(BuildInfo(appFolder: app))
        #expect(loaded == info)
        #expect(loaded.dictionary[SourceCheckout.folderKey] as? String == "/tmp/source repo")
        #expect(loaded.dictionary[SourceCheckout.commitKey] as? String == "abc123")
        #expect(loaded.checkout != nil)
    }

    @Test func rejectsIncompleteBuildInfo() throws {
        let app = try folder("install")
        try Data(#"{"SubbarSourceFolder":"/src"}"#.utf8).write(to: app.appending(path: BuildInfo.fileName))
        #expect(BuildInfo(appFolder: app) == nil)
    }

    @Test func enablesAndDisablesLaunchAtLogin() throws {
        let autostart = root.appending(path: "Config Home/autostart")
        let executable = root.appending(path: "My Apps/Subbar/subbar")
        let login = LaunchAtLogin(autostartFolder: autostart, executable: executable)
        #expect(!login.isEnabled)
        try login.set(true)
        #expect(login.isEnabled)
        let text = try String(contentsOf: login.file, encoding: .utf8)
        #expect(text.contains(#"Exec="\#(root.path)/My Apps/Subbar/subbar" --background"#))
        #expect(text.split(separator: "\n").contains { $0.hasPrefix("Exec=") && $0.hasSuffix(" --background") })
        try login.set(false)
        #expect(!login.isEnabled)
    }

    @Test func updatesInstalledHelperCopy() throws {
        let app = try folder("app")
        let helper = app.appending(path: ClaudeCodeInstall.helperName)
        try Data("#!/bin/sh\n".utf8).write(to: helper)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helper.path)
        let support = try folder("support")
        let installed = support.appending(path: "bin/\(ClaudeCodeInstall.helperName)")
        _ = try folder("support/bin")
        try Data("old".utf8).write(to: installed)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installed.path)
        let location = ClaudeHelperLocation(appFolder: app)
        #expect(location.isAvailable)
        location.updateInstalledCopy(support: support)
        #expect(try String(contentsOf: installed, encoding: .utf8) == "#!/bin/sh\n")
        #expect(FileManager.default.isExecutableFile(atPath: installed.path))
    }
}
