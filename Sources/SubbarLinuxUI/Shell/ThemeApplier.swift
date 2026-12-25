import Foundation
import GtkKit
import SubbarLinuxStyle
import SubbarState

@MainActor
package final class ThemeApplier {
    private let context: AppContext
    private let window: Window
    private let directory: URL
    private var observer: Live?
    nonisolated(unsafe) private var activePictureFile: URL?
    private var appliedPicture: Data?

    package init(
        context: AppContext,
        window: Window,
        directory: URL = FileManager.default.temporaryDirectory
    ) {
        self.context = context
        self.window = window
        self.directory = directory
        context.prefersDark = Styles.prefersDark
        Styles.onDarkChange { [weak context] isDark in context?.prefersDark = isDark }
        observer = Live { [weak self] in
            self?.applyCurrentTheme()
            return Box()
        }
    }

    deinit {
        removeBackdropFile(activePictureFile)
    }

    private func applyCurrentTheme() {
        guard let palette = context.palette else {
            removeBackdropFile(activePictureFile)
            activePictureFile = nil
            appliedPicture = nil
            return
        }
        let picture = nextPictureFile(for: palette.picture)
        Styles.load(css: SharedStyle.css(for: palette, picturePath: picture.path) + "\n" + ThemeControlsCSS.rules)
        removeBackdropFile(picture.previous)
        WindowBackdrop.apply(palette.style.backdrop, to: window)
    }

    private func nextPictureFile(for picture: Data?) -> (path: String?, previous: URL?) {
        guard let picture else {
            let previous = activePictureFile
            activePictureFile = nil
            appliedPicture = nil
            return (nil, previous)
        }
        if picture == appliedPicture,
           let current = activePictureFile,
           FileManager.default.fileExists(atPath: current.path) {
            return (current.path, nil)
        }
        let previous = activePictureFile
        let next = directory.appending(path: "subbar-backdrop-\(UUID().uuidString).jpg")
        do {
            try picture.write(to: next, options: .atomic)
            activePictureFile = next
            appliedPicture = picture
            return (next.path, previous)
        } catch {
            activePictureFile = nil
            appliedPicture = nil
            return (nil, previous)
        }
    }
}

private func removeBackdropFile(_ file: URL?) {
    guard let file else { return }
    try? FileManager.default.removeItem(at: file)
}
