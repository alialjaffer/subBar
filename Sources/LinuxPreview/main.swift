import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxServices
import SubbarLinuxStyle
import SubbarLinuxUI

let arguments = Array(CommandLine.arguments.dropFirst())
let usage = "usage: linux-preview <case|panel> <theme> <light|dark>\ncases: \(PreviewCases.names.joined(separator: " ")) panel\n"

guard arguments.count == 3, arguments[0] == "panel" || PreviewCases.builder(named: arguments[0]) != nil else {
    FileHandle.standardError.write(Data(usage.utf8))
    exit(2)
}

let folder = FileManager.default.fileExists(atPath: AppFolder.current.themes.path)
    ? AppFolder.current
    : AppFolder(url: URL(filePath: FileManager.default.currentDirectoryPath))
BundledFonts.register(folder: folder.fonts)
let suite = "com.subbar.linux-preview"
let defaults = UserDefaults(suiteName: suite) ?? .standard
defaults.removePersistentDomain(forName: suite)
let library = ThemeLibrary(
    stockFolder: folder.themes,
    customFolder: FileManager.default.temporaryDirectory.appending(path: "subbar-preview-themes"))
let context = makePreviewContext(library: library, defaults: defaults, prefersDark: arguments[2] == "dark")
let wanted = arguments[1].lowercased()
guard let theme = context.themes.themes.first(where: { $0.id.lowercased() == wanted || $0.name.lowercased() == wanted })
else {
    FileHandle.standardError.write(Data("unknown theme \(arguments[1])\n".utf8))
    exit(2)
}
context.themes.select(theme)

let application = Application(id: "com.subbar.linux-preview")
application.onActivate {
    guard let palette = context.palette else { return }
    Styles.load(css: SharedStyle.css(for: palette))
    IconSearch.addFolder(folder.icons)
    if arguments[0] == "panel" {
        let panel = PanelWindow(
            context: context, screens: PanelHarness.screens(), trayShown: { false }, quit: { application.quit() })
        application.add(panel.window)
        panel.present()
        Task {
            try? await Task.sleep(for: .seconds(4))
            panel.toggleSidePanel(.settings)
            try? await Task.sleep(for: .seconds(4))
            panel.closeSidePanel()
        }
        return
    }
    guard let build = PreviewCases.builder(named: arguments[0]) else { return }
    let window = themedWindow(title: "Subbar preview", palette: palette, content: build(context))
        .defaultSize(width: 360, height: 690)
    application.add(window)
    window.present()
}
exit(application.run())
