import Foundation
import Observation
import GtkKit
import SubbarLinuxStyle

@MainActor
public final class ThemeStyleSync {
    private let context: AppContext
    private let directory: URL
    nonisolated(unsafe) private var activePictureFile: URL?
    private var appliedPicture: Data?
    private var applied: LinuxPalette?

    public init(context: AppContext, directory: URL = FileManager.default.temporaryDirectory) {
        self.context = context
        self.directory = directory
    }

    deinit {
        removeBackdropFile(activePictureFile)
    }

    public func start() {
        apply()
    }

    private func apply() {
        var palette: LinuxPalette?
        withObservationTracking {
            palette = context.palette
        } onChange: { [weak self] in
            Task { @MainActor in self?.apply() }
        }
        guard let palette else {
            removeBackdropFile(activePictureFile)
            activePictureFile = nil
            appliedPicture = nil
            applied = nil
            return
        }
        guard palette != applied else { return }
        applied = palette
        let picture = nextPictureFile(for: palette.picture)
        Styles.load(css: SharedStyle.css(for: palette, picturePath: picture.path) + "\n" + ThemeControlsCSS.rules)
        removeBackdropFile(picture.previous)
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
