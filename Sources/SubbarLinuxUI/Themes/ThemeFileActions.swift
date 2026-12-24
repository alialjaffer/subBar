import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarState

@MainActor
enum ThemeFileActions {
    static let pictureFilter = FileFilter(
        name: "Pictures", patterns: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp", "*.tif", "*.tiff"])
    static let themeFilter = FileFilter(name: "Themes", patterns: ["*.json"])

    static func saveAsFile(_ theme: Theme, model: ThemeModel) {
        Task { @MainActor in
            guard let url = await Dialogs.saveFile(name: ThemeModel.shareName(of: theme)) else { return }
            model.export(theme, to: url)
        }
    }

    static func addThemes(model: ThemeModel) {
        Task { @MainActor in
            guard let url = await Dialogs.openFile(filter: themeFilter) else { return }
            model.add(from: url)
        }
    }

    static func choosePicture(model: ThemeModel, onFailure: @escaping @MainActor (String) -> Void) {
        Task { @MainActor in
            guard let url = await Dialogs.openFile(filter: pictureFilter) else { return }
            guard let data = PictureImport.jpeg(from: url) else {
                onFailure("This picture could not be read.")
                return
            }
            model.setPicture(data)
        }
    }

    static func showInFileManager(_ file: URL) {
        let launcher = gtk_uri_launcher_new(file.deletingLastPathComponent().absoluteString)
        gtk_uri_launcher_launch(launcher, nil, nil, nil, nil)
        g_object_unref(UnsafeMutableRawPointer(launcher))
    }
}
