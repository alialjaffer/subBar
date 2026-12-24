import Foundation
import Observation
import GtkKit
import SubbarLinuxStyle

@MainActor
public final class ThemeStyleSync {
    private let context: AppContext
    private let pictureFile = FileManager.default.temporaryDirectory.appending(
        path: "subbar-backdrop-\(UUID().uuidString).jpg")
    private var applied: LinuxPalette?

    public init(context: AppContext) {
        self.context = context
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
        guard let palette, palette != applied else { return }
        applied = palette
        Styles.load(css: SharedStyle.css(for: palette, picturePath: backdropPath(for: palette)) + "\n" + ThemeControlsCSS.rules)
    }

    private func backdropPath(for palette: LinuxPalette) -> String? {
        guard let picture = palette.picture else { return nil }
        do {
            try picture.write(to: pictureFile, options: .atomic)
            return pictureFile.path
        } catch {
            return nil
        }
    }
}
