import AppKit
import SubbarCore
import SubbarState

extension ThemeModel {
    func choosePicture() {
        FilePanels.open(.image, message: "Choose a picture for the background") { [weak self] file in
            guard let picture = Self.compressedPicture(at: file) else { return }
            self?.setPicture(picture)
        }
    }

    func chooseThemeFile() {
        FilePanels.open(.json, message: "Choose a Subbar theme file") { [weak self] in self?.add(from: $0) }
    }

    func export(_ theme: Theme) {
        FilePanels.save(.json, name: Self.shareName(of: theme)) { [weak self] file in
            self?.export(theme, to: file)
        }
    }

    func showInFinder(_ theme: Theme) {
        guard let file = file(of: theme) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([file])
    }

    private static func compressedPicture(at file: URL) -> Data? {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600,
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options)
        else { return nil }
        return NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.75])
    }
}
